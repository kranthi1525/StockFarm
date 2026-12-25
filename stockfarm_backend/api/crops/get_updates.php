<?php

require_once __DIR__ . '/bootstrap.php';

$user = authenticateCropRequest(
    $conn,
    "GET"
);


$cropId = requireCropId($_GET);


$page = filter_var(

    $_GET["page"] ?? 1,

    FILTER_VALIDATE_INT,

    [
        "options" => [
            "min_range" => 1,
            "max_range" => 100000
        ]
    ]
);


if ($page === false) {

    sendResponse(
        false,
        "Invalid page number",
        null,
        422
    );
}


getCultivationUpdates(

    $conn,

    (int) $user["id"],

    $cropId,

    $page
);