<?php

require_once __DIR__ . '/bootstrap.php';

require_once __DIR__
    . '/../../services/delivery_otp_service.php';

header('Cache-Control: no-store');

try {

    $user = authenticateDeliveryRequest(
        $conn,
        'POST',
        'customer'
    );

    $data = getJsonInput();

    $orderId = requireOrderPositiveInteger(
        $data['order_id'] ?? null,
        'order ID'
    );

    $result = generateDeliveryOtp(
        $conn,
        (int) $user['id'],
        $orderId
    );

    sendResponse(
        true,
        'OTP generated successfully',
        $result
    );

} catch (Throwable $e) {

    handleOrderError($e);
}