<?php

require_once __DIR__ . '/bootstrap.php';

$user = authenticateFarmRequest(
    $conn,
    "POST"
);

$data = getJsonInput();

createFarm(

    $conn,

    (int)$user["id"],

    $data
);