
<?php

require_once __DIR__ . '/order_service.php';
require_once __DIR__ . '/razorpay_service.php';

function getRefundRecord(
    mysqli $conn,
    int $refundId
): array {

    $stmt = $conn->prepare("
        SELECT
            dr.*,
            o.customer_id,
            o.listing_id,
            p.gateway_payment_id,
            p.amount_paise AS captured_amount

        FROM disaster_refunds dr

        JOIN disaster_reports r
            ON r.id = dr.disaster_report_id

        JOIN orders o
            ON o.id = dr.order_id

        JOIN payments p
            ON p.order_id = o.id

        WHERE dr.id = ?
        AND r.verification_status = 'approved'
        AND o.order_status = 'crop_failed'
        AND p.gateway = 'razorpay'
        AND p.payment_mode = 'test'
        AND p.payment_status IN (
            'captured',
            'partially_refunded',
            'refunded'
        )
    ");

    $stmt->bind_param("i", $refundId);
    $stmt->execute();

    $record = $stmt->get_result()->fetch_assoc();

    $stmt->close();

    if (!$record) {
        throw new OrderException(
            'Eligible refund not found',
            404
        );
    }

    return $record;
}


// Initiate refund only once.

function initiateCustomerRefund(
    mysqli $conn,
    int $refundId
): array {

    if (RAZORPAY_MODE !== 'test') {
        throw new OrderException(
            'Only test refunds are enabled',
            403
        );
    }

    $record = getRefundRecord(
        $conn,
        $refundId
    );

    $amount = (int) $record['refund_amount_paise'];

    $paymentId = $record['gateway_payment_id'];

    if (
        $amount <= 0
        || $amount > (int) $record['captured_amount']
        || $amount > (int) $record['original_amount_paise']
        || empty($paymentId)
    ) {
        throw new OrderException(
            'Invalid refund amount or payment',
            409
        );
    }

    // Atomically claim the refund.
    // Concurrent requests cannot initiate it twice.

    $stmt = $conn->prepare("
        UPDATE disaster_refunds
        SET refund_status = 'processing'
        WHERE id = ?
        AND refund_status = 'pending'
        AND gateway_refund_id IS NULL
    ");

    $stmt->bind_param("i", $refundId);
    $stmt->execute();

    $claimed = $stmt->affected_rows === 1;

    $stmt->close();

    if (!$claimed) {
        return getRefundRecord(
            $conn,
            $refundId
        );
    }

    try {

        $result = razorpayRequest(
            'POST',

            '/payments/' .
                rawurlencode($paymentId) .
                '/refund',

            [
                'amount' => $amount,

                'speed' => 'normal',

                'receipt' => 'SF-REF-' . $refundId,

                'notes' => [
                    'stockfarm_refund_id' =>
                        (string) $refundId
                ]
            ]
        );

        $gatewayRefundId = $result['id'] ?? '';

        if (
            empty($gatewayRefundId)
            || ($result['payment_id'] ?? '') !== $paymentId
            || (int) ($result['amount'] ?? 0) !== $amount
            || ($result['currency'] ?? '') !== 'INR'
        ) {
            throw new RuntimeException(
                'Refund response requires reconciliation'
            );
        }

        $gatewayStatus =
            $result['status'] ?? 'pending';

        $stmt = $conn->prepare("
            UPDATE disaster_refunds

            SET
                gateway_refund_id = ?,
                gateway_status = ?,
                failure_reason = NULL

            WHERE id = ?
        ");

        $stmt->bind_param(
            "ssi",
            $gatewayRefundId,
            $gatewayStatus,
            $refundId
        );

        $stmt->execute();
        $stmt->close();

        return refreshCustomerRefund(
            $conn,
            $refundId
        );

    } catch (Throwable $e) {

        // Never automatically retry an uncertain
        // gateway request: it may have succeeded.

        error_log($e->getMessage());

        $stmt = $conn->prepare("
            UPDATE disaster_refunds

            SET failure_reason =
                'Gateway reconciliation required'

            WHERE id = ?
        ");

        $stmt->bind_param("i", $refundId);
        $stmt->execute();
        $stmt->close();

        throw new OrderException(
            'Refund requires reconciliation. Do not retry manually.',
            409
        );
    }
}


// Verify refund status directly with Razorpay.

function refreshCustomerRefund(
    mysqli $conn,
    int $refundId
): array {

    if (RAZORPAY_MODE !== 'test') {
        throw new OrderException(
            'Only test refunds are enabled',
            403
        );
    }

    $record = getRefundRecord(
        $conn,
        $refundId
    );

    if (
        $record['refund_status'] === 'processed'
        || empty($record['gateway_refund_id'])
    ) {
        return $record;
    }

    $result = razorpayRequest(
        'GET',

        '/refunds/' .
            rawurlencode(
                $record['gateway_refund_id']
            )
    );

    $amount = (int) $record['refund_amount_paise'];

    if (
        ($result['id'] ?? '') !==
            $record['gateway_refund_id']

        || ($result['payment_id'] ?? '') !==
            $record['gateway_payment_id']

        || (int) ($result['amount'] ?? 0) !== $amount

        || ($result['currency'] ?? '') !== 'INR'
    ) {
        throw new OrderException(
            'Refund verification failed',
            409
        );
    }

    $gatewayStatus =
        $result['status'] ?? 'pending';

    $localStatus = match ($gatewayStatus) {
        'processed' => 'processed',
        'failed' => 'failed',
        default => 'processing'
    };

    $orderId = (int) $record['order_id'];

    $conn->begin_transaction();

    try {

        lockOrderListing(
            $conn,
            (int) $record['listing_id']
        );

        $stmt = $conn->prepare("
            SELECT refund_status
            FROM disaster_refunds
            WHERE id = ?
            FOR UPDATE
        ");

        $stmt->bind_param("i", $refundId);
        $stmt->execute();

        $current = $stmt
            ->get_result()
            ->fetch_assoc();

        $stmt->close();

        if (
            $current['refund_status'] === 'processed'
        ) {

            $conn->commit();

            return getRefundRecord(
                $conn,
                $refundId
            );
        }

        $stmt = $conn->prepare("
            UPDATE disaster_refunds

            SET
                refund_status = ?,
                gateway_status = ?,

                processed_at = CASE
                    WHEN ? = 'processed'
                    THEN UTC_TIMESTAMP()
                    ELSE NULL
                END

            WHERE id = ?
        ");

        $stmt->bind_param(
            "sssi",
            $localStatus,
            $gatewayStatus,
            $localStatus,
            $refundId
        );

        $stmt->execute();
        $stmt->close();

        if ($localStatus === 'processed') {

            $paymentStatus =
                $amount === (int)
                    $record['original_amount_paise']

                ? 'refunded'
                : 'partially_refunded';

            $stmt = $conn->prepare("
                UPDATE orders

                SET payment_status = ?

                WHERE id = ?
                AND order_status = 'crop_failed'
            ");

            $stmt->bind_param(
                "si",
                $paymentStatus,
                $orderId
            );

            $stmt->execute();
            $stmt->close();

            $stmt = $conn->prepare("
                UPDATE payments

                SET payment_status = ?

                WHERE order_id = ?
                AND gateway = 'razorpay'
                AND payment_mode = 'test'
            ");

            $stmt->bind_param(
                "si",
                $paymentStatus,
                $orderId
            );

            $stmt->execute();
            $stmt->close();
        }

        $conn->commit();

        return getRefundRecord(
            $conn,
            $refundId
        );

    } catch (Throwable $e) {

        $conn->rollback();

        throw $e;
    }
}


// Customer views their own refund.

function getCustomerRefund(
    mysqli $conn,
    int $customerId,
    int $orderId
): ?array {

    $stmt = $conn->prepare("
        SELECT
            dr.id AS refund_id,
            dr.original_amount_paise,
            dr.refund_amount_paise,

            (
                dr.original_amount_paise -
                dr.refund_amount_paise
            ) AS compensation_paise,

            dr.refund_status,
            dr.gateway_refund_id,
            dr.processed_at,

            r.disaster_type,
            r.review_remarks

        FROM disaster_refunds dr

        JOIN orders o
            ON o.id = dr.order_id

        JOIN disaster_reports r
            ON r.id = dr.disaster_report_id

        WHERE o.id = ?
        AND o.customer_id = ?
        AND r.verification_status = 'approved'
    ");

    $stmt->bind_param(
        "ii",
        $orderId,
        $customerId
    );

    $stmt->execute();

    $refund = $stmt->get_result()->fetch_assoc();

    $stmt->close();

    return $refund ?: null;
}
