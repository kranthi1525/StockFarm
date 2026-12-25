
<?php

require_once __DIR__ . '/order_service.php';
require_once __DIR__ . '/../config/config.php';


// ==========================================
// GET OWNED HARVEST CROP
// ==========================================

function getOwnedHarvestCrop(
    mysqli $conn,
    int $userId,
    int $cropId
): array {

    $stmt = $conn->prepare("
        SELECT
            c.id AS crop_id,
            c.crop_name,
            c.crop_variety,
            c.expected_yield_kg,
            c.cultivation_start_date,
            c.cultivation_status,
            c.actual_yield_kg,
            c.actual_harvest_date,
            c.is_active AS crop_active,

            f.farm_name,

            cl.id AS listing_id,
            cl.listing_status,
            cl.verification_status,
            cl.total_shares,
            cl.sold_shares,
            cl.reserved_shares

        FROM crops c

        INNER JOIN farms f
            ON c.farm_id = f.id

        INNER JOIN farmer_profiles fp
            ON f.farmer_id = fp.id

        INNER JOIN crop_listings cl
            ON cl.crop_id = c.id

        WHERE c.id = ?
        AND fp.user_id = ?

        LIMIT 1
    ");

    $stmt->bind_param("ii", $cropId, $userId);
    $stmt->execute();

    $crop = $stmt->get_result()->fetch_assoc();

    if (!$crop) {
        throw new OrderException(
            'Crop or listing not found.',
            404
        );
    }

    return $crop;
}


// ==========================================
// VALIDATE HARVEST DATE
// ==========================================

function validateHarvestDate(
    string $harvestDate,
    string $cultivationStartDate
): void {

    $timezone = new DateTimeZone('Asia/Kolkata');

    $date = DateTimeImmutable::createFromFormat(
        '!Y-m-d',
        $harvestDate,
        $timezone
    );

    if (
        !$date ||
        $date->format('Y-m-d') !== $harvestDate
    ) {
        throw new OrderException(
            'Invalid harvest date.',
            400
        );
    }

    $today = new DateTimeImmutable(
        'today',
        $timezone
    );

    if ($date > $today) {
        throw new OrderException(
            'Harvest date cannot be in the future.',
            400
        );
    }

    if ($harvestDate < $cultivationStartDate) {
        throw new OrderException(
            'Harvest date cannot be before cultivation.',
            400
        );
    }
}


// ==========================================
// VALIDATE AND STORE EVIDENCE IMAGE
// ==========================================

function storeHarvestEvidence(array $file): array {

    if (
        !isset($file['error']) ||
        $file['error'] !== UPLOAD_ERR_OK
    ) {
        throw new OrderException(
            'Please upload a valid evidence image.',
            400
        );
    }

    $tmpPath = $file['tmp_name'];

    if (!is_uploaded_file($tmpPath)) {
        throw new OrderException(
            'Invalid uploaded file.',
            400
        );
    }

    $fileSize = filesize($tmpPath);

    if (
        $fileSize === false ||
        $fileSize <= 0 ||
        $fileSize > MAX_HARVEST_IMAGE_SIZE
    ) {
        throw new OrderException(
            'Evidence image must be below 5 MB.',
            400
        );
    }

    $finfo = new finfo(FILEINFO_MIME_TYPE);

    $mimeType = $finfo->file($tmpPath);

    $allowedTypes = [
        'image/jpeg' => 'jpg',
        'image/png' => 'png'
    ];

    if (!isset($allowedTypes[$mimeType])) {
        throw new OrderException(
            'Only JPEG and PNG images are allowed.',
            400
        );
    }

    if (@getimagesize($tmpPath) === false) {
        throw new OrderException(
            'Invalid image content.',
            400
        );
    }

    if (!is_dir(HARVEST_EVIDENCE_STORAGE_PATH)) {

        if (
            !mkdir(
                HARVEST_EVIDENCE_STORAGE_PATH,
                0750,
                true
            ) &&
            !is_dir(HARVEST_EVIDENCE_STORAGE_PATH)
        ) {
            throw new RuntimeException(
                'Unable to create evidence directory.'
            );
        }
    }

    $fileName = bin2hex(random_bytes(24))
        . '.'
        . $allowedTypes[$mimeType];

    $filePath = HARVEST_EVIDENCE_STORAGE_PATH
        . '/'
        . $fileName;

    if (!move_uploaded_file($tmpPath, $filePath)) {
        throw new RuntimeException(
            'Unable to store evidence image.'
        );
    }

    return [
        'original_name' => substr(
            basename($file['name']),
            0,
            255
        ),
        'file_path' => $filePath,
        'mime_type' => $mimeType,
        'file_size' => $fileSize
    ];
}


// ==========================================
// INSERT EVIDENCE RECORD
// ==========================================

function insertHarvestEvidence(
    mysqli $conn,
    int $reportId,
    array $evidence
): int {

    $stmt = $conn->prepare("
        INSERT INTO harvest_evidence (
            harvest_report_id,
            original_name,
            file_path,
            mime_type,
            file_size
        )
        VALUES (?, ?, ?, ?, ?)
    ");

    $stmt->bind_param(
        "isssi",
        $reportId,
        $evidence['original_name'],
        $evidence['file_path'],
        $evidence['mime_type'],
        $evidence['file_size']
    );

    $stmt->execute();

    return (int) $conn->insert_id;
}


// ==========================================
// SUBMIT HARVEST REPORT
// ==========================================

function submitHarvestReport(
    mysqli $conn,
    int $userId,
    array $data,
    array $image
): array {

    $cropId = requireOrderPositiveInteger(
        $data['crop_id'] ?? null,
        'crop_id'
    );

    $yieldInput = trim(
        (string) ($data['reported_yield_kg'] ?? '')
    );

    if (
        !preg_match(
            '/^\d{1,11}(\.\d{1,3})?$/D',
            $yieldInput
        ) ||
        (float) $yieldInput <= 0
    ) {
        throw new OrderException(
            'Enter a valid harvested quantity.',
            400
        );
    }

    $harvestDate = trim(
        (string) ($data['harvest_date'] ?? '')
    );

    $description = trim(
        (string) ($data['description'] ?? '')
    );

    if (
        strlen($description) < 10 ||
        strlen($description) > 2000
    ) {
        throw new OrderException(
            'Description must contain 10 to 2000 bytes.',
            400
        );
    }

    $crop = getOwnedHarvestCrop(
        $conn,
        $userId,
        $cropId
    );

    validateHarvestDate(
        $harvestDate,
        $crop['cultivation_start_date']
    );

    $listingId = (int) $crop['listing_id'];

    $evidence = null;

    $conn->begin_transaction();

    try {

        // Use the same listing lock as the order system.

        lockOrderListing($conn, $listingId);

        $crop = getOwnedHarvestCrop(
            $conn,
            $userId,
            $cropId
        );

        if (
            (int) $crop['crop_active'] !== 1 ||
            $crop['cultivation_status'] !== 'harvest_ready'
        ) {
            throw new OrderException(
                'Crop must be in harvest-ready stage.',
                409
            );
        }

        if (
            $crop['verification_status'] !== 'approved' ||
            $crop['listing_status'] !== 'closed'
        ) {
            throw new OrderException(
                'An approved and closed listing is required.',
                409
            );
        }

        validateHarvestDate(
            $harvestDate,
            $crop['cultivation_start_date']
        );

        // Prevent duplicate active reports.

        $stmt = $conn->prepare("
            SELECT id
            FROM harvest_reports
            WHERE crop_id = ?
            AND verification_status IN (
                'pending',
                'approved'
            )
            LIMIT 1
            FOR UPDATE
        ");

        $stmt->bind_param("i", $cropId);
        $stmt->execute();

        if ($stmt->get_result()->fetch_assoc()) {
            throw new OrderException(
                'An active harvest report already exists.',
                409
            );
        }

        // Save the first evidence image.

        $evidence = storeHarvestEvidence($image);

        $stmt = $conn->prepare("
            INSERT INTO harvest_reports (
                crop_id,
                submitted_by,
                reported_yield_kg,
                harvest_date,
                description,
                verification_status,
                submitted_at
            )
            VALUES (
                ?, ?, ?, ?, ?,
                'pending',
                UTC_TIMESTAMP()
            )
        ");

        $stmt->bind_param(
            "iisss",
            $cropId,
            $userId,
            $yieldInput,
            $harvestDate,
            $description
        );

        $stmt->execute();

        $reportId = (int) $conn->insert_id;

        insertHarvestEvidence(
            $conn,
            $reportId,
            $evidence
        );

        $conn->commit();

        return [
            'harvest_report_id' => $reportId,
            'crop_id' => $cropId,
            'verification_status' => 'pending'
        ];

    } catch (Throwable $e) {

        $conn->rollback();

        if (
            $evidence !== null &&
            is_file($evidence['file_path'])
        ) {
            @unlink($evidence['file_path']);
        }

        throw $e;
    }
}


// ==========================================
// GET LATEST HARVEST REPORT
// ==========================================

function getFarmerHarvestReport(
    mysqli $conn,
    int $userId,
    int $cropId
): array {

    $crop = getOwnedHarvestCrop(
        $conn,
        $userId,
        $cropId
    );

    $stmt = $conn->prepare("
        SELECT
            id,
            crop_id,
            reported_yield_kg,
            verified_yield_kg,
            harvest_date,
            verified_harvest_date,
            description,
            verification_status,
            review_remarks,
            reviewed_at,
            submitted_at

        FROM harvest_reports

        WHERE crop_id = ?

        ORDER BY id DESC

        LIMIT 1
    ");

    $stmt->bind_param("i", $cropId);
    $stmt->execute();

    $report = $stmt->get_result()->fetch_assoc();

    $evidence = [];

    if ($report) {

        $report['id'] = (int) $report['id'];

        $report['crop_id'] = (int) $report['crop_id'];

        $report['reported_yield_kg'] =
            (float) $report['reported_yield_kg'];

        $report['verified_yield_kg'] =
            $report['verified_yield_kg'] !== null
                ? (float) $report['verified_yield_kg']
                : null;

        $reportId = $report['id'];

        $stmt = $conn->prepare("
            SELECT
                id,
                original_name,
                mime_type,
                file_size,
                uploaded_at

            FROM harvest_evidence

            WHERE harvest_report_id = ?

            ORDER BY id ASC
        ");

        $stmt->bind_param("i", $reportId);
        $stmt->execute();

        $result = $stmt->get_result();

        while ($row = $result->fetch_assoc()) {

            $row['id'] = (int) $row['id'];

            $row['file_size'] =
                (int) $row['file_size'];

            $evidence[] = $row;
        }
    }

    $canSubmit =
        (int) $crop['crop_active'] === 1 &&
        $crop['cultivation_status'] === 'harvest_ready' &&
        $crop['listing_status'] === 'closed' &&
        $crop['verification_status'] === 'approved' &&
        (
            !$report ||
            $report['verification_status'] === 'rejected'
        );

    return [
        'crop' => $crop,
        'harvest_report' => $report ?: null,
        'evidence' => $evidence,
        'can_submit' => $canSubmit,
        'can_upload_evidence' =>
            $report &&
            $report['verification_status'] === 'pending' &&
            count($evidence) < MAX_HARVEST_IMAGES
    ];
}


// ==========================================
// GET OWNED HARVEST REPORT
// ==========================================

function getOwnedHarvestReport(
    mysqli $conn,
    int $userId,
    int $reportId
): array {

    $stmt = $conn->prepare("
        SELECT
            hr.*,
            cl.id AS listing_id

        FROM harvest_reports hr

        INNER JOIN crops c
            ON hr.crop_id = c.id

        INNER JOIN farms f
            ON c.farm_id = f.id

        INNER JOIN farmer_profiles fp
            ON f.farmer_id = fp.id

        INNER JOIN crop_listings cl
            ON cl.crop_id = c.id

        WHERE hr.id = ?
        AND fp.user_id = ?

        LIMIT 1
    ");

    $stmt->bind_param("ii", $reportId, $userId);
    $stmt->execute();

    $report = $stmt->get_result()->fetch_assoc();

    if (!$report) {
        throw new OrderException(
            'Harvest report not found.',
            404
        );
    }

    return $report;
}


// ==========================================
// UPLOAD ADDITIONAL EVIDENCE
// ==========================================

function uploadHarvestEvidence(
    mysqli $conn,
    int $userId,
    int $reportId,
    array $image
): array {

    $report = getOwnedHarvestReport(
        $conn,
        $userId,
        $reportId
    );

    $listingId = (int) $report['listing_id'];

    $evidence = null;

    $conn->begin_transaction();

    try {

        lockOrderListing($conn, $listingId);

        $report = getOwnedHarvestReport(
            $conn,
            $userId,
            $reportId
        );

        if ($report['verification_status'] !== 'pending') {
            throw new OrderException(
                'Only pending reports accept evidence.',
                409
            );
        }

        $stmt = $conn->prepare("
            SELECT COUNT(*) AS total
            FROM harvest_evidence
            WHERE harvest_report_id = ?
        ");

        $stmt->bind_param("i", $reportId);
        $stmt->execute();

        $total = (int) $stmt
            ->get_result()
            ->fetch_assoc()['total'];

        if ($total >= MAX_HARVEST_IMAGES) {
            throw new OrderException(
                'Maximum evidence images reached.',
                409
            );
        }

        $evidence = storeHarvestEvidence($image);

        $evidenceId = insertHarvestEvidence(
            $conn,
            $reportId,
            $evidence
        );

        $conn->commit();

        return [
            'evidence_id' => $evidenceId,
            'harvest_report_id' => $reportId
        ];

    } catch (Throwable $e) {

        $conn->rollback();

        if (
            $evidence !== null &&
            is_file($evidence['file_path'])
        ) {
            @unlink($evidence['file_path']);
        }

        throw $e;
    }
}


// ==========================================
// GET OWNED EVIDENCE IMAGE
// ==========================================

function getOwnedHarvestEvidence(
    mysqli $conn,
    int $userId,
    int $evidenceId
): array {

    $stmt = $conn->prepare("
        SELECT he.*

        FROM harvest_evidence he

        INNER JOIN harvest_reports hr
            ON he.harvest_report_id = hr.id

        INNER JOIN crops c
            ON hr.crop_id = c.id

        INNER JOIN farms f
            ON c.farm_id = f.id

        INNER JOIN farmer_profiles fp
            ON f.farmer_id = fp.id

        WHERE he.id = ?
        AND fp.user_id = ?

        LIMIT 1
    ");

    $stmt->bind_param("ii", $evidenceId, $userId);
    $stmt->execute();

    $evidence = $stmt->get_result()->fetch_assoc();

    if (!$evidence) {
        throw new OrderException(
            'Evidence image not found.',
            404
        );
    }

    return $evidence;
}
