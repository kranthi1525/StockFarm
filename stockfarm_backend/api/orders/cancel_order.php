<?php

require_once __DIR__ . '/bootstrap.php';

try {

    $user = authenticateOrderRequest(
        $conn,
        'POST'
    );

    $data = getJsonInput();

    if (!is_array($data)) {
        throw new OrderException(
            'Invalid request body'
        );
    }

    $orderId = requireOrderPositiveInteger(
        $data['order_id'] ?? null,
        'order ID'
    );

    $customerId = (int) $user['id'];

    $order = cancelCustomerOrder(
        $conn,
        $customerId,
        $orderId
    );

    sendResponse(
        true,
        'Order reservation released',
        $order,
        200
    );

} catch (Throwable $e) {

    handleOrderError($e);
}