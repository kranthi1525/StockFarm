
<?php

require_once __DIR__ . '/harvest_service.php';


// ==========================================
// CONVERT KG TO INTEGER GRAMS
// ==========================================

function harvestKgToGrams($value): int {

    $value = trim((string) $value);

    if (!preg_match(
        '/^\d{1,11}(\.\d{1,3})?$/D',
        $value
    )) {
        throw new OrderException(
            'Invalid harvest quantity.',
            400
        );
    }

    $parts = explode('.', $value);

    $whole = (int) $parts[0];

    $fraction = (int) str_pad(
        $parts[1] ?? '',
        3,
        '0'
    );

    return ($whole * 1000) + $fraction;
}


function harvestGramsToKg(int $grams): string {

    return intdiv($grams, 1000)
        . '.'
        . str_pad(
            (string) ($grams % 1000),
            3,
            '0',
            STR_PAD_LEFT
        );
}


// ==========================================
// GET REPORT FOR REVIEW
// ==========================================

function getHarvestReviewReport(
    mysqli $conn,
    int $reportId,
    bool $lock = false
): array {

    $sql = "
        SELECT
            hr.*,
            cl.id AS listing_id,
            cl.total_shares,
            cl.sold_shares,
            cl.reserved_shares,
            cl.listing_status,
            cl.verification_status
                AS listing_verification_status,

            c.cultivation_status,
            c.cultivation_start_date,
            c.is_active AS crop_active

        FROM harvest_reports hr

        INNER JOIN crops c
            ON hr.crop_id = c.id

        INNER JOIN crop_listings cl
            ON c.id = cl.crop_id

        WHERE hr.id = ?
    ";

    if ($lock) {
        $sql .= " FOR UPDATE";
    }

    $stmt = $conn->prepare($sql);

    $stmt->bind_param("i", $reportId);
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
// APPROVE HARVEST REPORT
// ==========================================

function approveHarvestReport(
    mysqli $conn,
    int $adminId,
    int $reportId,
    array $data
): array {

    $verifiedGrams = harvestKgToGrams(
        $data['verified_yield_kg'] ?? ''
    );

    if ($verifiedGrams <= 0) {
        throw new OrderException(
            'Zero yield must use the crop failure workflow.',
            400
        );
    }

    $verifiedYield = harvestGramsToKg(
        $verifiedGrams
    );

    $harvestDate = trim(
        (string) ($data['verified_harvest_date'] ?? '')
    );

    $remarks = trim(
        (string) ($data['review_remarks'] ?? '')
    );

    if (
        strlen($remarks) < 10 ||
        strlen($remarks) > 2000
    ) {
        throw new OrderException(
            'Enter valid verification findings.',
            400
        );
    }

    $report = getHarvestReviewReport(
        $conn,
        $reportId
    );

    $listingId = (int) $report['listing_id'];

    $conn->begin_transaction();

    try {

        // Always lock listing before orders.

        lockOrderListing($conn, $listingId);

        $report = getHarvestReviewReport(
            $conn,
            $reportId,
            true
        );

        if ($report['verification_status'] !== 'pending') {
            throw new OrderException(
                'Report has already been reviewed.',
                409
            );
        }

        if (
            $report['cultivation_status'] !== 'harvest_ready' ||
            $report['listing_status'] !== 'closed' ||
            $report['listing_verification_status'] !== 'approved' ||
            (int) $report['crop_active'] !== 1
        ) {
            throw new OrderException(
                'Crop is not eligible for harvest approval.',
                409
            );
        }

        validateHarvestDate(
            $harvestDate,
            $report['cultivation_start_date']
        );

        // Release expired reservations that have
        // no associated payment records.

        releaseExpiredOrderReservations(
            $conn,
            $listingId
        );

        // Reload inventory after cleanup.

        $report = getHarvestReviewReport(
            $conn,
            $reportId,
            true
        );

        if ((int) $report['reserved_shares'] > 0) {
            throw new OrderException(
                'Unresolved share reservations exist. Reconcile payments before approval.',
                409
            );
        }

        // Check for unresolved order states.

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

        if ($stmt->get_result()->fetch_assoc()) {
            throw new OrderException(
                'Unresolved orders exist.',
                409
            );
        }

        // Prevent approval with inconsistent
        // or unresolved payment records.

        $stmt = $conn->prepare("
            SELECT p.id

            FROM payments p

            INNER JOIN orders o
                ON p.order_id = o.id

            WHERE o.listing_id = ?

            AND (
                p.payment_status IN (
                    'created',
                    'authorized'
                )
                OR (
                    p.payment_status = 'captured'
                    AND (
                        o.payment_status <> 'paid'
                        OR o.reservation_status <> 'converted'
                        OR o.order_status <> 'confirmed'
                    )
                )
            )

            LIMIT 1
            FOR UPDATE
        ");

        $stmt->bind_param("i", $listingId);
        $stmt->execute();

        if ($stmt->get_result()->fetch_assoc()) {
            throw new OrderException(
                'Payment reconciliation is required.',
                409
            );
        }

        // Retrieve confirmed customer orders.

        $stmt = $conn->prepare("
            SELECT
                id,
                shares,
                total_shares_snapshot,
                actual_quantity_kg

            FROM orders

            WHERE listing_id = ?
            AND order_status = 'confirmed'
            AND payment_status = 'paid'
            AND reservation_status = 'converted'

            ORDER BY id ASC

            FOR UPDATE
        ");

        $stmt->bind_param("i", $listingId);
        $stmt->execute();

        $orders = $stmt
            ->get_result()
            ->fetch_all(MYSQLI_ASSOC);

        $totalShares = (int) $report['total_shares'];

        if ($totalShares !== 100) {
            throw new OrderException(
                'Invalid listing share configuration.',
                409
            );
        }

        $soldShares = 0;

        foreach ($orders as $order) {

            if (
                (int) $order['total_shares_snapshot']
                    !== $totalShares ||
                (int) $order['shares'] <= 0 ||
                $order['actual_quantity_kg'] !== null
            ) {
                throw new OrderException(
                    'Invalid order allocation state.',
                    409
                );
            }

            $soldShares += (int) $order['shares'];
        }

        if (
            $soldShares !== (int) $report['sold_shares'] ||
            $soldShares > $totalShares
        ) {
            throw new OrderException(
                'Sold shares do not match confirmed orders.',
                409
            );
        }

        // ======================================
        // CALCULATE CUSTOMER ALLOCATIONS
        // ======================================

        $allocatedGrams = 0;

        $allocations = [];

        $updateOrder = $conn->prepare("
            UPDATE orders

            SET actual_quantity_kg = ?,
                updated_at = UTC_TIMESTAMP()

            WHERE id = ?
            AND actual_quantity_kg IS NULL
        ");

        foreach ($orders as $order) {

            $orderId = (int) $order['id'];

            $shares = (int) $order['shares'];

            $quantityGrams = intdiv(
                $verifiedGrams * $shares,
                $totalShares
            );

            $quantityKg = harvestGramsToKg(
                $quantityGrams
            );

            $updateOrder->bind_param(
                "si",
                $quantityKg,
                $orderId
            );

            $updateOrder->execute();

            if ($updateOrder->affected_rows !== 1) {
                throw new RuntimeException(
                    'Unable to allocate customer harvest.'
                );
            }

            $allocatedGrams += $quantityGrams;

            $allocations[] = [
                'order_id' => $orderId,
                'shares' => $shares,
                'actual_quantity_kg' => (float) $quantityKg
            ];
        }

        // ======================================
        // UPDATE CROP
        // ======================================

        $cropId = (int) $report['crop_id'];

        $stmt = $conn->prepare("
            UPDATE crops

            SET actual_yield_kg = ?,
                actual_harvest_date = ?,
                cultivation_status = 'harvested',
                updated_at = UTC_TIMESTAMP()

            WHERE id = ?
            AND cultivation_status = 'harvest_ready'
            AND actual_yield_kg IS NULL
        ");

        $stmt->bind_param(
            "ssi",
            $verifiedYield,
            $harvestDate,
            $cropId
        );

        $stmt->execute();

        if ($stmt->affected_rows !== 1) {
            throw new RuntimeException(
                'Unable to update harvested crop.'
            );
        }

        // ======================================
        // APPROVE HARVEST REPORT
        // ======================================

        $stmt = $conn->prepare("
            UPDATE harvest_reports

            SET verified_yield_kg = ?,
                verified_harvest_date = ?,
                verification_status = 'approved',
                reviewed_by = ?,
                review_remarks = ?,
                reviewed_at = UTC_TIMESTAMP()

            WHERE id = ?
            AND verification_status = 'pending'
        ");

        $stmt->bind_param(
            "ssisi",
            $verifiedYield,
            $harvestDate,
            $adminId,
            $remarks,
            $reportId
        );

        $stmt->execute();

        if ($stmt->affected_rows !== 1) {
            throw new RuntimeException(
                'Unable to approve harvest report.'
            );
        }

        $farmerGrams = $verifiedGrams - $allocatedGrams;

        $conn->commit();

        return [
            'harvest_report_id' => $reportId,
            'crop_id' => $cropId,
            'verification_status' => 'approved',
            'cultivation_status' => 'harvested',

            'verified_yield_kg' =>
                (float) $verifiedYield,

            'total_shares' => $totalShares,
            'sold_shares' => $soldShares,

            'allocated_customer_quantity_kg' =>
                (float) harvestGramsToKg($allocatedGrams),

            'farmer_retained_quantity_kg' =>
                (float) harvestGramsToKg($farmerGrams),

            'total_allocated_orders' =>
                count($allocations),

            'allocations' => $allocations
        ];

    } catch (Throwable $e) {

        $conn->rollback();

        throw $e;
    }
}


// REJECT HARVEST REPORT


function rejectHarvestReport(
    mysqli $conn,
    int $adminId,
    int $reportId,
    string $remarks
): array {

    $remarks = trim($remarks);

    if (
        strlen($remarks) < 10 ||
        strlen($remarks) > 2000
    ) {
        throw new OrderException(
            'Enter a valid rejection reason.',
            400
        );
    }

    $report = getHarvestReviewReport(
        $conn,
        $reportId
    );

    $listingId = (int) $report['listing_id'];

    $conn->begin_transaction();

    try {

        lockOrderListing($conn, $listingId);

        $report = getHarvestReviewReport(
            $conn,
            $reportId,
            true
        );

        if ($report['verification_status'] !== 'pending') {
            throw new OrderException(
                'Report has already been reviewed.',
                409
            );
        }

        $stmt = $conn->prepare("
            UPDATE harvest_reports

            SET verification_status = 'rejected',
                reviewed_by = ?,
                review_remarks = ?,
                reviewed_at = UTC_TIMESTAMP()

            WHERE id = ?
            AND verification_status = 'pending'
        ");

        $stmt->bind_param(
            "isi",
            $adminId,
            $remarks,
            $reportId
        );

        $stmt->execute();

        if ($stmt->affected_rows !== 1) {
            throw new RuntimeException(
                'Unable to reject report.'
            );
        }

        $conn->commit();

        return [
            'harvest_report_id' => $reportId,
            'verification_status' => 'rejected',
            'review_remarks' => $remarks
        ];

    } catch (Throwable $e) {

        $conn->rollback();

        throw $e;
    }
}
