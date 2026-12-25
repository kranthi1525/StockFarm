<?php

require_once __DIR__ . "/../../config/database.php";
require_once __DIR__ . "/../../helpers/request.php";
require_once __DIR__ . "/../../middleware/auth.php";

requireMethod("GET");

$user = authenticateUser($conn);

unset($user["token_id"]);

sendResponse(
    true,
    "User details retrieved successfully",
    $user
);