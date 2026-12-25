<?php


require_once __DIR__ . "/../../config/database.php";
require_once __DIR__ . "/../../helpers/request.php";
require_once __DIR__ . "/../../middleware/auth.php";

requireMethod("POST");

$user = authenticateUser($conn);

$tokenId = $user["token_id"];

try{

    $query = "UPDATE auth_tokens SET revoked_at = NOW() WHERE ID = ?";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "i", $tokenId);

    mysqli_stmt_execute($stmt);

    mysqli_stmt_close($stmt);

    sendResponse(
        true,
        "Logout successful"
    );
} catch (Throwable $e) {

    error_log($e->getMessage());

    sendResponse(
        false,
        "Logout failed: " . $e->getMessage(),
        [
            "error" => $e->getMessage(),
            "file" => $e->getFile(),
            "line" => $e->getLine(),
            "code" => $e->getCode()
        ],
        500
    );
}