<?php

require_once __DIR__ . '/bootstrap.php';

try {

    authenticateOrderRequest($conn, 'GET');

    $agreement = getPurchaseAgreement();

    sendResponse(
        true,
        'Purchase agreement retrieved successfully',
        $agreement,
        200
    );

} catch (Throwable $e) {

    handleOrderError($e);
}