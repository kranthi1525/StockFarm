
<?php

require_once __DIR__ . '/order_service.php';
require_once __DIR__ . '/delivery_service.php';


function getDisasterCrop(
    mysqli $conn,
    int $cropId
): array {

    $stmt = $conn->prepare("
        SELECT
            c.id AS crop_id,
            c.cultivation_status,
            c.is_active,
            cl.id AS listing_id,
            cl.listing_status,
            cl.verification_status,
            fp.user_id AS farmer_id

        FROM crops c

        JOIN crop_listings cl
            ON cl.crop_id = c.id

        JOIN farms f
            ON f.id = c.farm_id

        JOIN farmer_profiles fp
            ON fp.id = f.farmer_id

        WHERE c.id = ?
    ");

    $stmt->bind_param("i", $cropId);
    $stmt->execute();

    $crop = $stmt->get_result()->fetch_assoc();

    $stmt->close();

    if (!$crop) {
        throw new OrderException(
            'Crop not found',
            404
        );
    }

    return $crop;
}


// FARMER REPORTS DISASTER

function reportCropDisaster(
    mysqli $conn,
    int $farmerId,
    array $data
): array {

    $cropId = requireOrderPositiveInteger(
        $data['crop_id'] ?? null,
        'crop ID'
    );

    $type = $data['disaster_type'] ?? '';

    $allowedTypes = [
        'flood',
        'drought',
        'cyclone',
        'pest_attack',
        'crop_disease',
        'other'
    ];

    if (!in_array($type, $allowedTypes, true)) {

        throw new OrderException(
            'Invalid disaster type'
        );
    }

    $description = requireDeliveryText(
        $data['description'] ?? null,
        'description',
        10,
        2000
    );

    $loss = requireOrderPositiveInteger(
        $data['estimated_loss_paise'] ?? null,
        'estimated loss'
    );

    $crop = getDisasterCrop($conn, $cropId);

    if ((int) $crop['farmer_id'] !== $farmerId) {

        throw new OrderException(
            'Crop not found',
            404
        );
    }

    $listingId = (int) $crop['listing_id'];

    $conn->begin_transaction();

    try {

        lockOrderListing($conn, $listingId);

        $crop = getDisasterCrop($conn, $cropId);

        if (
            (int) $crop['farmer_id'] !== $farmerId
            || (int) $crop['is_active'] !== 1
            || $crop['verification_status'] !== 'approved'
            || !in_array(
                $crop['cultivation_status'],
                ['planned', 'cultivating', 'harvest_ready'],
                true
            )
        ) {

            throw new OrderException(
                'Crop is not eligible for disaster reporting',
                409
            );
        }

        $stmt = $conn->prepare("
            SELECT id
            FROM disaster_reports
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

        $existing = $stmt
            ->get_result()
            ->fetch_assoc();

        $stmt->close();

        if ($existing) {

            throw new OrderException(
                'Disaster report already exists',
                409
            );
        }

        $previousStatus = $crop['listing_status'];

        $stmt = $conn->prepare("
            INSERT INTO disaster_reports (
                crop_id,
                reported_by,
                disaster_type,
                description,
                estimated_loss_paise,
                previous_listing_status
            )

            VALUES (?, ?, ?, ?, ?, ?)
        ");

        $stmt->bind_param(
            "iissis",
            $cropId,
            $farmerId,
            $type,
            $description,
            $loss,
            $previousStatus
        );

        $stmt->execute();

        $reportId = $conn->insert_id;

        $stmt->close();

        // Freeze new purchases.

        $stmt = $conn->prepare("
            UPDATE crop_listings
            SET listing_status = 'paused'
            WHERE id = ?
            AND listing_status = 'published'
        ");

        $stmt->bind_param("i", $listingId);

        $stmt->execute();
        $stmt->close();

        $conn->commit();

        return [
            'report_id' => $reportId,
            'verification_status' => 'pending'
        ];

    } catch (Throwable $e) {

        $conn->rollback();

        throw $e;
    }
}


// ADMIN APPROVES VERIFIED CROP FAILURE

function approveCropDisaster(
    mysqli $conn,
    int $adminId,
    array $data
): array {

    $reportId = requireOrderPositiveInteger(
        $data['report_id'] ?? null,
        'report ID'
    );

    $verifiedLoss = filter_var(
        $data['verified_loss_paise'] ?? null,
        FILTER_VALIDATE_INT
    );

    $percentage = filter_var(
        $data['compensation_percentage'] ?? null,
        FILTER_VALIDATE_INT
    );

    if (
        $verifiedLoss === false
        || $verifiedLoss < 0
        || $percentage === false
        || $percentage < 0
        || $percentage > 50
    ) {

        throw new OrderException(
            'Invalid compensation details'
        );
    }

    $remarks = requireDeliveryText(
        $data['review_remarks'] ?? null,
        'review remarks',
        10,
        2000
    );

    $stmt = $conn->prepare("
        SELECT crop_id
        FROM disaster_reports
        WHERE id = ?
    ");

    $stmt->bind_param("i", $reportId);
    $stmt->execute();

    $report = $stmt->get_result()->fetch_assoc();

    $stmt->close();

    if (!$report) {

        throw new OrderException(
            'Report not found',
            404
        );
    }

    $cropId = (int) $report['crop_id'];

    $crop = getDisasterCrop($conn, $cropId);

    $listingId = (int) $crop['listing_id'];

    $conn->begin_transaction();

    try {

        lockOrderListing($conn, $listingId);

        $crop = getDisasterCrop($conn, $cropId);

        if (!in_array(
            $crop['cultivation_status'],
            ['planned', 'cultivating', 'harvest_ready'],
            true
        )) {

            throw new OrderException(
                'Crop cannot be marked failed',
                409
            );
        }

        $stmt = $conn->prepare("
            SELECT *
            FROM disaster_reports
            WHERE id = ?
            FOR UPDATE
        ");

        $stmt->bind_param("i", $reportId);
        $stmt->execute();

        $report = $stmt
            ->get_result()
            ->fetch_assoc();

        $stmt->close();

        if (
            !$report
            || $report['verification_status'] !== 'pending'
        ) {

            throw new OrderException(
                'Report already reviewed',
                409
            );
        }

        // Do not finalize failure while reservations
        // or unresolved payments exist.

        $stmt = $conn->prepare("
            SELECT id
            FROM orders
            WHERE listing_id = ?
            AND (
                order_status = 'pending_payment'
                OR reservation_status = 'reserved'
            )
            LIMIT 1
            FOR UPDATE
        ");

        $stmt->bind_param("i", $listingId);
        $stmt->execute();

        $pending = $stmt
            ->get_result()
            ->fetch_assoc();

        $stmt->close();

        if ($pending) {

            throw new OrderException(
                'Reconcile pending orders first',
                409
            );
        }

        $stmt = $conn->prepare("
            SELECT p.id
            FROM payments p
            JOIN orders o ON o.id = p.order_id
            WHERE o.listing_id = ?
            AND p.payment_status IN (
                'created',
                'authorized'
            )
            LIMIT 1
            FOR UPDATE
        ");

        $stmt->bind_param("i", $listingId);
        $stmt->execute();

        $pendingPayment = $stmt
            ->get_result()
            ->fetch_assoc();

        $stmt->close();

        if ($pendingPayment) {

            throw new OrderException(
                'Unresolved payments exist',
                409
            );
        }

        // Retrieve all eligible paid orders.

        $stmt = $conn->prepare("
            SELECT
                id,
                total_amount_paise

            FROM orders

            WHERE listing_id = ?
            AND payment_status = 'paid'
            AND order_status = 'confirmed'
            AND reservation_status = 'converted'

            ORDER BY id

            FOR UPDATE
        ");

        $stmt->bind_param("i", $listingId);
        $stmt->execute();

        $orders = $stmt
            ->get_result()
            ->fetch_all(MYSQLI_ASSOC);

        $stmt->close();

        $totalCollected = 0;

        foreach ($orders as $order) {

            $totalCollected +=
                (int) $order['total_amount_paise'];
        }

        // Calculate compensation.

        $maximumCompensation = intdiv(
            $totalCollected * $percentage,
            100
        );

        $compensation = min(
            $maximumCompensation,
            $verifiedLoss
        );

        $refundPool =
            $totalCollected - $compensation;

        $remainingRefund = $refundPool;

        $remainingCollected = $totalCollected;

        // Generate pending refund obligations.

        foreach ($orders as $order) {

            $orderId = (int) $order['id'];

            $originalAmount =
                (int) $order['total_amount_paise'];

            $refundAmount = intdiv(
                $remainingRefund * $originalAmount,
                $remainingCollected
            );

            $remainingRefund -= $refundAmount;

            $remainingCollected -= $originalAmount;

            $stmt = $conn->prepare("
                INSERT INTO disaster_refunds (
                    disaster_report_id,
                    order_id,
                    original_amount_paise,
                    refund_amount_paise
                )

                VALUES (?, ?, ?, ?)
            ");

            $stmt->bind_param(
                "iiii",
                $reportId,
                $orderId,
                $originalAmount,
                $refundAmount
            );

            $stmt->execute();
            $stmt->close();

            $stmt = $conn->prepare("
                UPDATE orders
                SET order_status = 'crop_failed'
                WHERE id = ?
            ");

            $stmt->bind_param("i", $orderId);

            $stmt->execute();
            $stmt->close();
        }

        // Close crop listing.

        $stmt = $conn->prepare("
            UPDATE crop_listings
            SET
                listing_status = 'closed',
                closed_at = UTC_TIMESTAMP()
            WHERE id = ?
        ");

        $stmt->bind_param("i", $listingId);
        $stmt->execute();
        $stmt->close();

        // Mark cultivation as failed.

        $stmt = $conn->prepare("
            UPDATE crops
            SET cultivation_status = 'failed'
            WHERE id = ?
        ");

        $stmt->bind_param("i", $cropId);
        $stmt->execute();
        $stmt->close();

        // Finalize disaster report.

        $stmt = $conn->prepare("
            UPDATE disaster_reports

            SET
                verification_status = 'approved',
                verified_loss_paise = ?,
                compensation_percentage = ?,
                total_collected_paise = ?,
                farmer_compensation_paise = ?,
                customer_refund_paise = ?,
                reviewed_by = ?,
                review_remarks = ?,
                reviewed_at = UTC_TIMESTAMP()

            WHERE id = ?
        ");

        $stmt->bind_param(
            "iiiiiisi",
            $verifiedLoss,
            $percentage,
            $totalCollected,
            $compensation,
            $refundPool,
            $adminId,
            $remarks,
            $reportId
        );

        $stmt->execute();
        $stmt->close();

        $conn->commit();

        return [
            'report_id' => $reportId,
            'verification_status' => 'approved',
            'affected_orders' => count($orders),
            'total_collected_paise' => $totalCollected,
            'farmer_compensation_paise' => $compensation,
            'customer_refund_paise' => $refundPool,
            'refunds_processed' => false
        ];

    } catch (Throwable $e) {

        $conn->rollback();

        throw $e;
    }
}


function requireNoPendingDisaster(
    mysqli $conn,
    int $cropId
): void {

    $stmt = $conn->prepare("
        SELECT id
        FROM disaster_reports
        WHERE crop_id = ?
        AND verification_status = 'pending'
        LIMIT 1
    ");

    $stmt->bind_param("i", $cropId);
    $stmt->execute();

    $report = $stmt
        ->get_result()
        ->fetch_assoc();

    $stmt->close();

    if ($report) {

        throw new OrderException(
            'Crop is under disaster verification',
            409
        );
    }
}