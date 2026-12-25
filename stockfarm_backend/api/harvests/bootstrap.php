<?php

require_once __DIR__ . '/../orders/bootstrap.php';

require_once __DIR__
    . '/../../services/harvest_service.php';

function authenticateHarvestRequest(
    mysqli $conn,
    string $method
): array {

    requireMethod($method);

    $user = authenticateUser($conn);

    requireRole($user, 'farmer');

    return $user;
}