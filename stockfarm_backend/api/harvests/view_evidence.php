
<?php
ob_start();

require_once __DIR__ . '/bootstrap.php';

try {

    $user = authenticateHarvestRequest(
        $conn,
        'GET'
    );

    $evidenceId = requireOrderPositiveInteger(
        $_GET['evidence_id'] ?? null,
        'evidence_id'
    );

    $evidence = getOwnedHarvestEvidence(
        $conn,
        (int) $user['id'],
        $evidenceId
    );

    $storagePath = realpath(
        HARVEST_EVIDENCE_STORAGE_PATH
    );

    $filePath = realpath(
        $evidence['file_path']
    );

    if (
        $storagePath === false ||
        $filePath === false ||
        !is_file($filePath) ||
        !is_readable($filePath)
    ) {
        throw new OrderException(
            'Evidence file not found.',
            404
        );
    }

    // Normalize paths for Windows and Linux.

    $root = rtrim(
        str_replace('\\', '/', $storagePath),
        '/'
    ) . '/';

    $normalizedFile = str_replace(
        '\\',
        '/',
        $filePath
    );

    if (PHP_OS_FAMILY === 'Windows') {
        $root = strtolower($root);
        $normalizedFile = strtolower(
            $normalizedFile
        );
    }

    // Prevent access outside private storage.

    if (strpos($normalizedFile, $root) !== 0) {
        throw new OrderException(
            'Invalid evidence path.',
            403
        );
    }

    $finfo = new finfo(FILEINFO_MIME_TYPE);

    $mimeType = $finfo->file($filePath);

    if (
        !in_array(
            $mimeType,
            ['image/jpeg', 'image/png'],
            true
        )
    ) {
        throw new OrderException(
            'Unsupported image type.',
            415
        );
    }

    // Remove unwanted whitespace or other output.

    while (ob_get_level() > 0) {
        ob_end_clean();
    }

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

