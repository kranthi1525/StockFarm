<?php

require_once __DIR__ . '/bootstrap.php';

try {

    authenticateMarketplaceRequest(
        $conn,
        'GET'
    );

    $listingId = marketplaceInteger(
        $_GET,
        'listing_id',
        0,
        1,
        PHP_INT_MAX
    );

    getMarketplaceListing(
        $conn,
        $listingId
    );

} catch (Throwable $e) {

    error_log(
        'Marketplace details error: '
        . $e->getMessage()
    );

    sendResponse(
        false,
        'Unable to fetch listing details: '
        . $e->getMessage(),
        [
            'error' => $e->getMessage(),
            'file' => $e->getFile(),
            'line' => $e->getLine(),
            'code' => $e->getCode()
        ],
        500
    );
}