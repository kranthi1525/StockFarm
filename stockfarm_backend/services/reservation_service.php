<?php

require_once __DIR__ . '/payment_service.php';

function releaseAbandonedTestReservation(
    mysqli $conn,
    int $orderId,
    int $customerId
): int {

    // Only allow this expiry policy in test mode.
    if (RAZORPAY_MODE !== 'test') {
        throw new RuntimeException(
            'Live payment expiry is not enabled'
        );
    }

    $order = getPaymentOrder(
        $conn,
        $customerId,
        $orderId
    );

    $payment = getOrderPayment(
        $conn,
        $orderId,
        false
    );

    if (!$payment) {
        return 0;
    }

    if (
        empty($payment['gateway_order_id'])
        || $payment['payment_status'] !== 'created'
        || !empty($payment['gateway_payment_id'])
    ) {
        return 0;
    }

    $gatewayOrderId = $payment['gateway_order_id'];

    // Check the gateway order.

    $gatewayOrder = razorpayRequest(
        'GET',
        '/orders/' . rawurlencode($gatewayOrderId)
    );

    if (
        ($gatewayOrder['id'] ?? '') !== $gatewayOrderId
        || (int) ($gatewayOrder['amount'] ?? 0)
            !== (int) $order['total_amount_paise']
        || ($gatewayOrder['currency'] ?? '')
            !== $order['currency']
        || !isset($gatewayOrder['amount_paid'])
        || (int) $gatewayOrder['amount_paid'] !== 0
        || !in_array(
            $gatewayOrder['status'] ?? '',
            ['created', 'attempted'],
            true
        )
    ) {
        return 0;
    }

    // Check every payment associated with the order.

    $response = razorpayRequest(
        'GET',
        '/orders/' . rawurlencode($gatewayOrderId)
        . '/payments'
    );

    $items = $response['items'] ?? null;

    if (
        !is_array($items)
        || !isset($response['count'])
        || (int) $response['count'] !== count($items)
    ) {
        return 0;
    }

    foreach ($items as $item) {

        // Only failed attempts are eligible for release.

        if (
            ($item['order_id'] ?? '') !== $gatewayOrderId
            || ($item['status'] ?? '') !== 'failed'
        ) {
            return 0;
        }
    }

    $listingId = (int) $order['listing_id'];

    $conn->begin_transaction();

    try {

        // Always lock the listing before the order.

        lockOrderListing($conn, $listingId);

        $stmt = $conn->prepare("
            SELECT *
            FROM orders
            WHERE id = ?
              AND customer_id = ?
              AND order_status = 'pending_payment'
              AND payment_status = 'pending'
              AND reservation_status = 'reserved'
              AND reservation_expires_at
                  <= UTC_TIMESTAMP()
            FOR UPDATE
        ");

        $stmt->bind_param(
            "ii",
            $orderId,
            $customerId
        );

        $stmt->execute();

        $lockedOrder = $stmt
            ->get_result()
            ->fetch_assoc();

        $stmt->close();

        if (!$lockedOrder) {

            $conn->commit();

            return 0;
        }

        // Recheck the local payment under lock.

        $lockedPayment = getOrderPayment(
            $conn,
            $orderId,
            true
        );

        if (
            !$lockedPayment
            || $lockedPayment['payment_status']
                !== 'created'
            || $lockedPayment['gateway_order_id']
                !== $gatewayOrderId
            || !empty(
                $lockedPayment['gateway_payment_id']
            )
        ) {

            $conn->commit();

            return 0;
        }

        $shares = (int) $lockedOrder['shares'];

        $paymentId = (int) $lockedPayment['id'];

        // Release inventory.

        $stmt = $conn->prepare("
            UPDATE crop_listings
            SET reserved_shares =
                    reserved_shares - ?,
                updated_at = UTC_TIMESTAMP()
            WHERE id = ?
              AND reserved_shares >= ?
        ");

        $stmt->bind_param(
            "iii",
            $shares,
            $listingId,
            $shares
        );

        $stmt->execute();

        if ($stmt->affected_rows !== 1) {

            throw new RuntimeException(
                'Reservation inventory mismatch'
            );
        }

        $stmt->close();

        // Expire the customer order.

        $stmt = $conn->prepare("
            UPDATE orders
            SET order_status = 'expired',
                reservation_status = 'released',
                payment_status = 'failed',
                cancelled_at = UTC_TIMESTAMP(),
                updated_at = UTC_TIMESTAMP()
            WHERE id = ?
              AND reservation_status = 'reserved'
        ");

        $stmt->bind_param("i", $orderId);

        $stmt->execute();

        if ($stmt->affected_rows !== 1) {

            throw new RuntimeException(
                'Order expiry failed'
            );
        }

        $stmt->close();

        // Retain payment history.
        // This is local cancellation, not gateway cancellation.

        $reason = 'Test reservation expired; '
                . 'monitor for late gateway payment';

        $stmt = $conn->prepare("
            UPDATE payments
            SET payment_status = 'cancelled',
                failure_reason = ?,
                updated_at = UTC_TIMESTAMP()
            WHERE id = ?
              AND payment_status = 'created'
        ");

        $stmt->bind_param(
            "si",
            $reason,
            $paymentId
        );

        $stmt->execute();

        if ($stmt->affected_rows !== 1) {

            throw new RuntimeException(
                'Payment expiry update failed'
            );
        }

        $stmt->close();

        $conn->commit();

        return $shares;

    } catch (Throwable $e) {

        $conn->rollback();

        throw $e;
    }
}

function cleanupExpiredReservations(
    mysqli $conn,
    int $listingId
): array {

    $summary = [
        'released_shares' => 0,
        'confirmed_orders' => 0,
        'unresolved_orders' => []
    ];

    // Release expired orders without payment records.

    $conn->begin_transaction();

    try {

        lockOrderListing($conn, $listingId);

        $summary['released_shares'] =
            releaseExpiredOrderReservations(
                $conn,
                $listingId
            );

        $conn->commit();

    } catch (Throwable $e) {

        $conn->rollback();

        throw $e;
    }

    // Find expired orders with payment records.

    $stmt = $conn->prepare("
        SELECT DISTINCT
            o.id,
            o.customer_id
        FROM orders o
        INNER JOIN payments p
            ON p.order_id = o.id
        WHERE o.listing_id = ?
          AND o.order_status = 'pending_payment'
          AND o.payment_status = 'pending'
          AND o.reservation_status = 'reserved'
          AND o.reservation_expires_at
              <= UTC_TIMESTAMP()
        ORDER BY o.id
        LIMIT 5
    ");

    $stmt->bind_param("i", $listingId);

    $stmt->execute();

    $orders = $stmt
        ->get_result()
        ->fetch_all(MYSQLI_ASSOC);

    $stmt->close();

    foreach ($orders as $order) {

        $orderId = (int) $order['id'];

        $customerId = (int) $order['customer_id'];

        try {

            // First reconcile existing payments.

            $response = reconcileCustomerPayment(
                $conn,
                $customerId,
                $orderId
            );

            if ($response['status'] === 'paid') {

                $summary['confirmed_orders']++;

                continue;
            }

            if (in_array(
                $response['status'],
                ['pending', 'attempt_failed'],
                true
            )) {

                $released =
                    releaseAbandonedTestReservation(
                        $conn,
                        $orderId,
                        $customerId
                    );

                $summary['released_shares'] +=
                    $released;

                if ($released > 0) {
                    continue;
                }
            }

            $summary['unresolved_orders'][] =
                $orderId;

        } catch (Throwable $e) {

            error_log(
                '[Reservation Cleanup] Order '
                . $orderId . ': '
                . $e->getMessage()
            );

            $summary['unresolved_orders'][] =
                $orderId;
        }
    }

    return $summary;
}