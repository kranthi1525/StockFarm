<?php

require_once __DIR__ . '/bootstrap.php';

try {

    requireMethod('POST');

    $user = authenticateUser($conn);

    requireRole($user, 'admin');

    $data = getJsonInput();

    $refundId = requireOrderPositiveInteger(
        $data['refund_id'] ?? null,
        'refund ID'
    );

    $result = refreshCustomerRefund(
        $conn,
        $refundId
    );

    sendResponse(
        true,
        'Refund status retrieved',
        $result
    );

} catch (Throwable $e) {

    handleOrderError($e);
}