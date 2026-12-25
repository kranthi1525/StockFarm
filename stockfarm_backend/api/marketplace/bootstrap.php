<?php

require_once __DIR__ . '/../../config/database.php';

require_once __DIR__ . '/../../helpers/request.php';
require_once __DIR__ . '/../../helpers/response.php';
require_once __DIR__ . '/../../helpers/validation.php';

require_once __DIR__ . '/../../middleware/auth.php';

require_once __DIR__ . '/../../services/marketplace_service.php';


function authenticateMarketplaceRequest(
    mysqli $conn,
    string $method = 'GET'
): array {

    requireMethod($method);

    $user = authenticateUser($conn);

    requireRole($user, 'customer');

    return $user;
}