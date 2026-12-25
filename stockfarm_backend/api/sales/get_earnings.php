<?php

require_once __DIR__ . '/bootstrap.php';

try {

    $user = authenticateSalesRequest(
        $conn,
        'GET'
    );

    $result = getFarmerEarnings(

        $conn,

        (int) $user['id']
    );

    sendResponse(

        true,

        'Farmer earnings retrieved successfully',

        $result,

        200
    );

} catch (Throwable $e) {

    handleOrderError($e);
}