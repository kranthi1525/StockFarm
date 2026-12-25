<?php

require_once __DIR__ . '/bootstrap.php';

try {

    $user = authenticateSalesRequest(
        $conn,
        'GET'
    );

    $page = requireOrderPositiveInteger(
        $_GET['page'] ?? 1,
        'page'
    );

    $limit = requireOrderPositiveInteger(
        $_GET['limit'] ?? 10,
        'limit'
    );

    $result = getFarmerCropSales(

        $conn,

        (int) $user['id'],

        $page,

        $limit
    );

    sendResponse(

        true,

        'Crop sales retrieved successfully',

        $result,

        200
    );

} catch (Throwable $e) {

    handleOrderError($e);
}