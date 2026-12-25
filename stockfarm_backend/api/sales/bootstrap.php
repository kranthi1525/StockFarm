<?php

require_once __DIR__ . '/../orders/bootstrap.php';

require_once __DIR__
    . '/../../services/farmer_sales_service.php';


function authenticateSalesRequest(
    mysqli $conn,
    string $method
): array {

    requireMethod($method);

    $user = authenticateUser($conn);

    requireRole($user, 'farmer');

    return $user;
}