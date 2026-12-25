<?php

ob_start();

require_once __DIR__ . '/bootstrap.php';

requireMethod("GET");

$user = authenticateUser($conn);


$updateId = filter_var(

    $_GET["update_id"] ?? null,

    FILTER_VALIDATE_INT,

    [
        "options" => [
            "min_range" => 1
        ]
    ]
);


if ($updateId === false) {

    sendResponse(
        false,
        "Invalid cultivation update ID",
        null,
        422
    );
}


viewCultivationUpdateImage(

    $conn,

    $user,

    $updateId
);