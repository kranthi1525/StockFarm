<?php

require_once __DIR__ . '/bootstrap.php';

$user = authenticateCropRequest(
    $conn,
    "GET"
);

getApprovedFarms(
    $conn,
    (int) $user["id"]
);