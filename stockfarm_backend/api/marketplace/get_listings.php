<?php

require_once __DIR__ . '/bootstrap.php';

try {

    authenticateMarketplaceRequest(
        $conn,
        'GET'
    );

    getMarketplaceListings(
        $conn,
        $_GET
    );

} catch (Throwable $e) {

    error_log(
        'Marketplace listings error: '
        . $e->getMessage()
    );

    sendResponse(
        false,
        'Unable to fetch marketplace listings',
        null,
        500
    );
}