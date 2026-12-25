<?php

require_once __DIR__ . '/bootstrap.php';

try {

    requireMethod('POST');

    $user = authenticateUser($conn);

    requireRole($user, 'farmer');

    requireVerifiedFarmer($conn, $user);

    $data = getJsonInput();

    $result = reportCropDisaster(
        $conn,
        (int) $user['id'],
        $data
    );

    sendResponse(
        true,
        'Disaster reported successfully',
        $result
    );

} catch (Throwable $e) {

    handleOrderError($e);
}