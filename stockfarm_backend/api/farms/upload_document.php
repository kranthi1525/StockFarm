<?php

require_once __DIR__ . '/bootstrap.php';

$user = authenticateFarmRequest(
    $conn,
    "POST"
);

uploadFarmDocument(

    $conn,

    (int)$user["id"],

    $_POST,

    $_FILES
);