<?php

require_once __DIR__ . '/bootstrap.php';

try {

    $user = authenticateDeliveryRequest(
        $conn,
        'POST',
        'customer'
    );

    $data = getJsonInput();

    $orderId = requireOrderPositiveInteger(
        $data['order_id'] ?? null,
        'order ID'
    );

    $result = selectOrderFulfilment(
        $conn,
        (int) $user['id'],
        $orderId,
        $data
    );

    sendResponse(
        true,
        'Fulfilment method selected successfully',
        $result
    );

} catch (Throwable $e) {

    handleOrderError($e);
}