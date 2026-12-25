<?php

require_once __DIR__ . '/bootstrap.php';

$user = authenticateFarmRequest(
    $conn,
    "POST"
);

$data = getJsonInput();

submitFarm(

    $conn,

    (int)$user["id"],

    $data
);