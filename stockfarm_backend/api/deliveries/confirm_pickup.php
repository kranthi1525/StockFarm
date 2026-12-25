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

    $result = confirmPickupSchedule(
        $conn,
        (int) $user['id'],
        $orderId,
        $data
    );

    sendResponse(
        true,
        'Pickup schedule confirmed successfully',
        $result
    );

} catch (Throwable $e) {

    handleOrderError($e);
}