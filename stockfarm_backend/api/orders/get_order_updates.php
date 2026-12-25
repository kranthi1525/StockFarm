<?php

require_once __DIR__ . '/bootstrap.php';

require_once __DIR__
    . '/../../services/order_tracking_service.php';

try {

    $user = authenticateOrderRequest(
        $conn,
        'GET'
    );

    $orderId = requireOrderPositiveInteger(
        $_GET['order_id'] ?? null,
        'order_id'
    );

    $page = requireOrderPositiveInteger(
        $_GET['page'] ?? 1,
        'page'
    );

    $limit = requireOrderPositiveInteger(
        $_GET['limit'] ?? 10,
        'limit'
    );

    $result = getCustomerOrderUpdates(

        $conn,

        (int) $user['id'],

        $orderId,

        $page,

        $limit
    );

    sendResponse(

        true,

        'Cultivation updates retrieved successfully',

        $result,

        200
    );

} catch (Throwable $e) {

    handleOrderError($e);
}