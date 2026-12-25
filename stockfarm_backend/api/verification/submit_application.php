<?php

require_once __DIR__ . "/../../config/database.php";
require_once __DIR__ . "/../../helpers/request.php";
require_once __DIR__ . "/../../middleware/auth.php";
require_once __DIR__ . "/../../services/verification_service.php";

requireMethod("POST");

$user = authenticateUser($conn);

requireRole($user, "farmer");

$data = getJsonInput();

submitVerificationApplication(
    $conn,
    (int) $user["id"],
    $data
);