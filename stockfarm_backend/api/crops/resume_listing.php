<?php

require_once __DIR__ . '/bootstrap.php';

$user = authenticateCropRequest(
    $conn,
    "POST"
);

$data = getJsonInput();

changeCropListingStatus(
    $conn,
    (int) $user["id"],
    $data,
    "resume"
);