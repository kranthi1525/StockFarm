<?php

require_once __DIR__ . '/bootstrap.php';

$user = authenticateCropRequest(
    $conn,
    "POST"
);

$data = getJsonInput();


updateCultivationStatus(

    $conn,

    (int) $user["id"],

    $data
);