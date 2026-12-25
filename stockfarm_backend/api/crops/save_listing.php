<?php

require_once __DIR__ . '/bootstrap.php';

$user = authenticateCropRequest(
    $conn,
    "POST"
);

$data = getJsonInput();

saveCropListing(
    $conn,
    (int) $user["id"],
    $data
);