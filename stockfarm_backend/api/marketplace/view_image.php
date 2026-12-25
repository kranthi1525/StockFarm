<?php
ob_start();

try {

    require_once __DIR__ . '/bootstrap.php';

    authenticateMarketplaceRequest(
        $conn,
        'GET'
    );

    $imageId = marketplaceInteger(
        $_GET,
        'image_id',
        0,
        1,
        PHP_INT_MAX
    );

    // Remove unwanted output from included PHP files.
    if (ob_get_level() > 0) {
        ob_clean();
    }

    // Fetch and stream the crop photograph.
    viewMarketplaceImage(
        $conn,
        $imageId
    );

    if (ob_get_level() > 0) {
        ob_end_flush();
    }

    exit;

} catch (Throwable $e) {

    // Remove unwanted output before returning JSON.
    while (ob_get_level() > 0) {
        ob_end_clean();
    }

    error_log(
        'Marketplace image error: '
        . $e->getMessage()
    );

    if (!headers_sent()) {

        header_remove('Content-Length');
        header('Content-Type: application/json; charset=UTF-8');

        http_response_code(500);

        echo json_encode([
            'success' => false,
            'message' => 'Unable to fetch crop image',
            'data' => null
        ]);
    }

    exit;
}