<?php

require_once __DIR__ . '/bootstrap.php';

require_once __DIR__
    . '/../../services/reservation_service.php';

try {

    requireMethod('POST');

    $user = authenticateUser($conn);

    requireRole($user, 'admin');

    $data = getJsonInput();

    $listingId = requireOrderPositiveInteger(
        $data['listing_id'] ?? null,
        'listing ID'
    );

    $result = cleanupExpiredReservations(
        $conn,
        $listingId
    );

    sendResponse(
        true,
        'Reservation cleanup completed',
        $result
    );

} catch (Throwable $e) {

    handleOrderError($e);
}