
<?php

ob_start();

require_once __DIR__ . '/bootstrap.php';

require_once __DIR__
    . '/../../services/order_tracking_service.php';
require_once __DIR__ . '/../../config/config.php';

try {

    $user = authenticateOrderRequest(
        $conn,
        'GET'
    );

    $orderId = requireOrderPositiveInteger(
        $_GET['order_id'] ?? null,
        'order_id'
    );

    $updateId = requireOrderPositiveInteger(
        $_GET['update_id'] ?? null,
        'update_id'
    );

    $image = getCustomerOrderUpdateImage(

        $conn,

        (int) $user['id'],

        $orderId,

        $updateId
    );


    // Resolve the private storage directory.

    $storageDirectory = realpath(
        CROP_UPDATE_STORAGE_PATH
    );

    if ($storageDirectory === false) {

        throw new RuntimeException(
            'Cultivation storage directory unavailable'
        );
    }


    // Resolve the stored image path.

    $storedPath = $image['image_path'];

    $filePath = realpath($storedPath);

    // Support paths stored relative to the
    // cultivation image storage directory.

    if ($filePath === false) {

        $filePath = realpath(
            $storageDirectory
            . DIRECTORY_SEPARATOR
            . $storedPath
        );
    }


    // Ensure the image exists.

    if (
        $filePath === false
        || !is_file($filePath)
        || !is_readable($filePath)
    ) {

        throw new OrderException(
            'Image file not found',
            404
        );
    }


    // Prevent access outside the private directory.

    $normalizedDirectory = rtrim(
        str_replace('\\', '/', $storageDirectory),
        '/'
    ) . '/';

    $normalizedFile = str_replace(
        '\\',
        '/',
        $filePath
    );

    // Windows file paths are case insensitive.

    if (PHP_OS_FAMILY === 'Windows') {

        $normalizedDirectory = strtolower(
            $normalizedDirectory
        );

        $normalizedFile = strtolower(
            $normalizedFile
        );
    }

    if (
        strpos(
            $normalizedFile,
            $normalizedDirectory
        ) !== 0
    ) {

        throw new OrderException(
            'Image access denied',
            403
        );
    }


    // Verify actual file MIME type.

    $finfo = new finfo(FILEINFO_MIME_TYPE);

    $mimeType = $finfo->file($filePath);

    $allowedMimeTypes = [

        'image/jpeg',

        'image/png'
    ];

    if (!in_array(
        $mimeType,
        $allowedMimeTypes,
        true
    )) {

        throw new OrderException(
            'Unsupported image format',
            415
        );
    }


    // Clear unwanted output before sending image.

    while (ob_get_level() > 0) {

        ob_end_clean();
    }


    // Send protected image.

    http_response_code(200);

    header('Content-Type: ' . $mimeType);

    header(
        'Content-Length: ' . filesize($filePath)
    );

    header('Content-Disposition: inline');

    header('Cache-Control: private, no-store');

    header('X-Content-Type-Options: nosniff');

    readfile($filePath);

    exit;

} catch (Throwable $e) {

    while (ob_get_level() > 0) {

        ob_end_clean();
    }

    handleOrderError($e);
}
