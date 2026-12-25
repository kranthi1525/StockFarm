<?php

require_once __DIR__ . '/bootstrap.php';

try {

    requireMethod('POST');

    $user = authenticateUser($conn);

    requireRole($user, 'admin');

    $data = getJsonInput();

    $result = approveCropDisaster(
        $conn,
        (int) $user['id'],
        $data
    );

    sendResponse(
        true,
        'Crop failure verified successfully',
        $result
    );

} catch (Throwable $e) {

    handleOrderError($e);
}