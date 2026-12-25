<?php

require_once __DIR__ . '/../../config/database.php';

require_once __DIR__ . '/../../helpers/request.php';

require_once __DIR__ . '/../../helpers/response.php';

require_once __DIR__ . '/../../helpers/validation.php';

require_once __DIR__ . '/../../middleware/auth.php';

require_once __DIR__ . '/../../services/crop_service.php';

require_once __DIR__ . '/../../services/listing_service.php';

require_once __DIR__ . '/../../services/cultilvation_service.php';



function authenticateCropRequest(
    mysqli $conn,
    string $method
): array {
    
    requireMethod($method);

    $user = authenticateUser($conn);

    requireRole($user, "farmer");

    requireVerifiedFarmer($conn, $user);

    return $user;
}