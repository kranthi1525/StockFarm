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

    $payment = createRazorpayPayment(
        $conn,
        (int) $user['id'],
        $orderId
    );

    sendResponse(
        true,
        'Payment initialized successfully',
        $payment,
        200
    );

} catch (Throwable $e) {

    handleOrderError($e);
}