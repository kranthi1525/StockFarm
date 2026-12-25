<?php

require_once __DIR__ . '/bootstrap.php';

require_once __DIR__
    . '/../../services/delivery_otp_service.php';

try {

    $user = authenticateDeliveryRequest(
        $conn,
        'POST',
        'farmer'
    );

    requireVerifiedFarmer($conn, $user);

    $data = getJsonInput();

    $orderId = requireOrderPositiveInteger(
        $data['order_id'] ?? null,
        'order ID'
    );

    $otp = $data['otp'] ?? '';

    if (!is_string($otp)) {

        throw new OrderException(
            'Invalid OTP'
        );
    }

    $result = verifyDeliveryOtp(
        $conn,
        (int) $user['id'],
        $orderId,
        $otp
    );

    if (($result['verified'] ?? true) === false) {

        sendResponse(
            false,
            'Incorrect OTP',
            null,
            422
        );

        exit;
    }

    sendResponse(
        true,
        'Order completed successfully',
        $result
    );

} catch (Throwable $e) {

    handleOrderError($e);
}