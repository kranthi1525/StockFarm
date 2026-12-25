<?php

require_once __DIR__ . '/bootstrap.php';

try {

    $user = authenticateSalesRequest(
        $conn,
        'GET'
    );

    $listingId = requireOrderPositiveInteger(
        $_GET['listing_id'] ?? null,
        'listing_id'
    );

    $page = requireOrderPositiveInteger(
        $_GET['page'] ?? 1,
        'page'
    );

    $limit = requireOrderPositiveInteger(
        $_GET['limit'] ?? 10,
        'limit'
    );

    $result = getFarmerSaleOrders(

        $conn,

        (int) $user['id'],

        $listingId,

        $page,

        $limit
    );

    sendResponse(

        true,

        'Sale orders retrieved successfully',

        $result,

        200
    );

} catch (Throwable $e) {

    handleOrderError($e);
}