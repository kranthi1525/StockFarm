<?php

require_once __DIR__ . '/bootstrap.php';

try {

    authenticateMarketplaceRequest(
        $conn,
        'GET'
    );

    getMarketplaceLocations($conn);

} catch (Throwable $e) {

    error_log(
        'Marketplace locations error: '
        . $e->getMessage()
    );

    sendResponse(
        false,
        'Unable to fetch marketplace locations',
        null,
        500
    );
}