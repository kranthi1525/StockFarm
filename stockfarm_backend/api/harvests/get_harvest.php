<?php

require_once __DIR__ . '/bootstrap.php';

try {

    $user = authenticateHarvestRequest(
        $conn,
        'GET'
    );

    $cropId = requireOrderPositiveInteger(
        $_GET['crop_id'] ?? null,
        'crop_id'
    );

    $data = getFarmerHarvestReport(
        $conn,
        (int) $user['id'],
        $cropId
    );

    sendResponse(
        true,
        'Harvest details retrieved successfully.',
        $data,
        200
    );

} catch (Throwable $e) {

    handleOrderError($e);
}