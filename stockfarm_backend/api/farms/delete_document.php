<?php

require_once __DIR__ . '/bootstrap.php';

$user = authenticateFarmRequest(
    $conn,
    "POST"
);

$data = getJsonInput();

deleteFarmDocument(

    $conn,

    (int)$user["id"],

    $data
);