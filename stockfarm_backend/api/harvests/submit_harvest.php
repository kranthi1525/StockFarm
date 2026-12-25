<?php

require_once __DIR__ . '/bootstrap.php';

try {

    $user = authenticateHarvestRequest(
        $conn,
        'POST'
    );

    requireVerifiedFarmer(
        $conn,
        $user
    );

    if (!isset($_FILES['file'])) {
        throw new OrderException(
            'Harvest evidence image is required.',
            400
        );
    }

    $data = submitHarvestReport(
        $conn,
        (int) $user['id'],
        $_POST,
        $_FILES['file']
    );

    sendResponse(
        true,
        'Harvest submitted for verification.',
        $data,
        201
    );

} catch (Throwable $e) {

    handleOrderError($e);
}