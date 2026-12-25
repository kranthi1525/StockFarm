<?php

require_once __DIR__ . '/bootstrap.php';

$user = authenticateCropRequest(
    $conn,
    "GET"
);

$cropId = requireCropId($_GET);

getCropDetails(
    $conn,
    (int) $user["id"],
    $cropId
);