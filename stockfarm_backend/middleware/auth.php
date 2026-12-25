
<?php

require_once __DIR__ . "/../helpers/response.php";

function authenticateUser(mysqli $conn): array {

    // Retrieve Authorization header
    $authorization = $_SERVER["HTTP_AUTHORIZATION"]
        ?? $_SERVER["REDIRECT_HTTP_AUTHORIZATION"]
        ?? "";

    // Alternative header retrieval
    if (empty($authorization) && function_exists("getallheaders")) {

        $headers = getallheaders();

        foreach ($headers as $key => $value) {

            if (strcasecmp($key, "Authorization") === 0) {
                $authorization = $value;
                break;
            }
        }
    }

    // Validate Bearer token
    if (!preg_match(
        '/^Bearer\s+([a-f0-9]{64})$/i',
        trim($authorization),
        $matches
    )) {
        sendResponse(
            false,
            "Authentication required",
            null,
            401
        );
    }

    $token = $matches[1];

    $tokenHash = hash("sha256", $token);

    

    $query = "SELECT
                  u.id,
                  u.full_name,
                  u.email,
                  u.phone,
                  u.role,
                  u.status,
                  t.id AS token_id
              FROM auth_tokens t
              INNER JOIN users u
                  ON t.user_id = u.id
              WHERE t.token_hash = ?
                  AND t.expires_at > NOW()
                  AND t.revoked_at IS NULL
              LIMIT 1";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "s", $tokenHash);

    mysqli_stmt_execute($stmt);

    $result = mysqli_stmt_get_result($stmt);

    $user = mysqli_fetch_assoc($result);

    mysqli_stmt_close($stmt);

    if (!$user) {
        sendResponse(
            false,
            "Invalid or expired token",
            null,
            401
        );
    }

    if ($user["status"] !== "active") {
        sendResponse(
            false,
            "Account is not active",
            null,
            403
        );
    }

    return $user;
}

function requireRole(array $user, string $role): void {

    if ($user["role"] !== $role) {
        sendResponse(
            false,
            "Access denied",
            null,
            403
        );
    }
}

function requireVerifiedFarmer(
    mysqli $conn,
    array $user
): void {
    
    requireRole($user,  "farmer");

    $userId = (int)$user["id"];

    $query = "SELECT verification_status FROM farmer_profiles WHERE user_id = ? LIMIT 1";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "i", $userId);

    mysqli_stmt_execute($stmt);

    $result = mysqli_stmt_get_result($stmt);

    $profile = mysqli_fetch_assoc($result);

    mysqli_stmt_close($stmt);

    if(!$profile || $profile["verification_status"] !== "verified"){

        sendResponse(
            false,
            "Farmer verfication requried",
            null,
            403,
        );
    }
}
