<?php

require_once __DIR__ . '/bootstrap.php';

try {

    $user = authenticateOrderRequest(
        $conn,
        'POST'
    );

    $data = getJsonInput();

    $orderId = requireOrderPositiveInteger(
        $data['order_id'] ?? null,
        'order_id'
    );

    $result = reconcileCustomerPayment(
        $conn,
        (int) $user['id'],
        $orderId
    );

    sendResponse(
        true,
        $result['message'],
        $result,
        200
    );

} catch (Throwable $e) {

    handleOrderError($e);
}