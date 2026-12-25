<?php


require_once __DIR__ . '/bootstrap.php';
require_once __DIR__
    . '/../../services/reservation_service.php';

try {

    $user = authenticateOrderRequest(
        $conn,
        'POST'
    );

    $data = getJsonInput();

    if(!is_array($data)){
        throw new OrderException(
            'Invalid request body'
        );
    }

    $listingId = requireOrderPositiveInteger(
        $data['listing_id'] ?? null,
        'listing ID'
    );

    cleanupExpiredReservations(
        $conn,
        $listingId
    );

    $customerId = (int) $user['id'];

    $result = createCustomerOrder(
        $conn,
        $customerId,
        $data
    );

    sendResponse(
        true,

        $result['created'] ? 'Order Created and shares reserved successfully' : 'Existing order retrived successfully',

        $result['order'],

        $result['created'] ? 201 : 200
    );
} catch (Throwable $e){

    handleOrderError($e);

}