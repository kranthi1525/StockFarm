<?php

require_once __DIR__ . '/bootstrap.php';

$user = authenticateFarmRequest(
    $conn,
    "GET"
);

getFarms(

    $conn,

    (int)$user["id"]
);