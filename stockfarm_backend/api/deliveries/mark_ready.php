<?php

require_once __DIR__ . '/bootstrap.php';

try {

    $user = authenticateDeliveryRequest(
        $conn,
        'POST',
        'farmer'
    );

    requireVerifiedFarmer($conn, $user);

    $data = getJsonInput();

    $orderId = requireOrderPositiveInteger(
        $data['order_id'] ?? null,
        'order ID'
    );

    $result = markPickupReady(
        $conn,
        (int) $user['id'],
        $orderId
    );

    sendResponse(
        true,
        'Produce is ready for pickup',
        $result
    );

} catch (Throwable $e) {

    handleOrderError($e);
}