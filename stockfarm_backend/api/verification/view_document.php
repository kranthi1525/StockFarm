<?php

require_once __DIR__ . "/../../config/database.php";
require_once __DIR__ . "/../../helpers/request.php";
require_once __DIR__ . "/../../middleware/auth.php";
require_once __DIR__ . "/../../services/verification_service.php";

requireMethod("GET");

$user = authenticateUser($conn);

$documentId = filter_var(
    $_GET["document_id"] ?? null,
    FILTER_VALIDATE_INT,
    ["options" => ["min_range" => 1]]
);

if (!$documentId) {

    sendResponse(
        false,
        "Invalid document ID",
        null,
        422
    );
}

viewVerificationDocument(
    $conn,
    $user,
    $documentId
);
