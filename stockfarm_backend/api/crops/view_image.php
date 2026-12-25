<?php
ob_start();
require_once __DIR__ . '/bootstrap.php';

requireMethod("GET");

$user = authenticateUser($conn);

$imageId = filter_var(
    $_GET["image_id"] ?? null,
    FILTER_VALIDATE_INT,
    ["options" => ["min_range" => 1]]
);

if ($imageId === false) {

    sendResponse(
        false,
        "Invalid image ID",
        null,
        422
    );
}

viewCropImage(
    $conn,
    $user,
    $imageId
);