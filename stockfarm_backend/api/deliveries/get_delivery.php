<?php

require_once __DIR__ . '/bootstrap.php';

try {

    requireMethod('GET');

    $user = authenticateUser($conn);

    if (!in_array(
        $user['role'],
        ['customer', 'farmer'],
        true
    )) {

        throw new OrderException(
            'Access denied',
            403
        );
    }

    $orderId = requireOrderPositiveInteger(
        $_GET['order_id'] ?? null,
        'order ID'
    );

    $result = getDeliveryDetails(
        $conn,
        (int) $user['id'],
        $user['role'],
        $orderId
    );

    sendResponse(
        true,
        'Delivery details retrieved successfully',
        $result
    );

} catch (Throwable $e) {

    handleOrderError($e);
}