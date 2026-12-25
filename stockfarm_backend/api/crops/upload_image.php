<?php

require_once __DIR__ . '/bootstrap.php';

$user = authenticateCropRequest(
    $conn,
    "POST"
);

uploadCropImage(
    $conn,
    (int) $user["id"],
    $_POST,
    $_FILES
);