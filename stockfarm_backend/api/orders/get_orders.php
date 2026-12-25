<?php

require_once __DIR__ . '/bootstrap.php';

try {

    $user = authenticateOrderRequest(
        $conn,
        'GET'
    );

    $filter = $_GET['filter'] ?? 'all';

    if (!is_string($filter)) {

        throw new OrderException(
            'Invalid order filter',
            400
        );
    }

    $page = requireOrderPositiveInteger(
        $_GET['page'] ?? 1,
        'page'
    );

    $limit = requireOrderPositiveInteger(
        $_GET['limit'] ?? 10,
        'limit'
    );

    $result = getCustomerOrders(

        $conn,

        (int) $user['id'],

        $filter,

        $page,

        $limit
    );

    sendResponse(

        true,

        'Orders retrieved successfully',

        $result,

        200
    );

} catch (Throwable $e) {

    handleOrderError($e);
}