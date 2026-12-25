<?php

require_once __DIR__ . '/bootstrap.php';

try {

    $user = authenticateOrderRequest(
        $conn,
        'GET'
    );

    $customerId = (int) $user['id'];

    $orderId = requireOrderPositiveInteger(
        $_GET['order_id'] ?? null,
        'order ID'
    );

    $order = getCustomerOrder(
        $conn,
        $customerId,
        $orderId
    );

    sendResponse(
        true,
        'Order retrieved successfully',
        $order,
        200
    );

} catch (Throwable $e) {

    handleOrderError($e);
}