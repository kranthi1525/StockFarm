<?php

require_once __DIR__
    . '/../orders/bootstrap.php';

require_once __DIR__
    . '/../../services/delivery_service.php';

function authenticateDeliveryRequest(
    mysqli $conn,
    string $method,
    string $role
): array {

    requireMethod($method);

    $user = authenticateUser($conn);

    requireRole($user, $role);

    return $user;
}