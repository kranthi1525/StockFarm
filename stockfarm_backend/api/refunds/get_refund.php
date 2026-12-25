<?php

require_once __DIR__ . '/bootstrap.php';

try {

    requireMethod('GET');

    $user = authenticateUser($conn);

    requireRole($user, 'customer');

    $orderId = requireOrderPositiveInteger(
        $_GET['order_id'] ?? null,
        'order ID'
    );

    $result = getCustomerRefund(
        $conn,
        (int) $user['id'],
        $orderId
    );

    sendResponse(
        true,
        'Refund details retrieved',
        $result
    );

} catch (Throwable $e) {

    handleOrderError($e);
}