<?php

require_once __DIR__ . '/bootstrap.php';

$user = authenticateFarmRequest(
    $conn,
    "GET"
);

$farmId = requireFarmId($_GET);

getFarmDetails(

    $conn,

    (int)$user["id"],

    $farmId
);