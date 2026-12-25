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

    $result = acceptDeliveryQuotation(
        $conn,
        (int) $user['id'],
        $orderId,
        $data
    );

    sendResponse(
        true,
        'Delivery quotation accepted successfully',
        $result
    );

} catch (Throwable $e) {

    handleOrderError($e);
}