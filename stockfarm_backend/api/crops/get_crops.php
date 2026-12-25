<?php

require_once __DIR__ . '/bootstrap.php';

$user = authenticateCropRequest(
    $conn,
    "GET"
);

getCrops(
    $conn,
    (int) $user["id"]
);