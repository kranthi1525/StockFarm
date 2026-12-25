<?php

require_once __DIR__ . '/bootstrap.php';

$user = authenticateCropRequest(
    $conn,
    "POST"
);


// Support both JSON and multipart requests.

$contentType = strtolower(
    $_SERVER["CONTENT_TYPE"] ?? ""
);

if (str_starts_with(
    $contentType,
    "application/json"
)) {

    $data = getJsonInput();

    $files = [];

} else {

    $data = $_POST;

    $files = $_FILES;
}


addCultivationUpdate(

    $conn,

    (int) $user["id"],

    $data,

    $files
);