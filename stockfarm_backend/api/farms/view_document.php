<?php

require_once __DIR__ . '/bootstrap.php';

requireMethod("GET");

$user = authenticateUser($conn);


$documentId = filter_var(

    $_GET["document_id"] ?? null,

    FILTER_VALIDATE_INT,

    ["options" => ["min_range" => 1]]
);


if ($documentId === false) {

    sendResponse(
        false,
        "Invalid document ID",
        null,
        422
    );
}


viewFarmDocument(

    $conn,

    $user,

    $documentId
);