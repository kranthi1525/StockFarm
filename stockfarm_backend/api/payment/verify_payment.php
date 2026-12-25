<?php

require_once __DIR__ . '/bootstrap.php';

try {

    $user = authenticateOrderRequest(
        $conn,
        'POST'
    );

    $data = getJsonInput();

    $orderId = requireOrderPositiveInteger(
        $data['order_id'] ?? null,
        'order_id'
    );

    $gatewayOrderId =
        $data['razorpay_order_id'] ?? '';

    $gatewayPaymentId =
        $data['razorpay_payment_id'] ?? '';

    $signature =
        $data['razorpay_signature'] ?? '';

    if (
        !is_string($gatewayOrderId)
        || !preg_match(
            '/^order_[a-zA-Z0-9]{1,90}$/',
            $gatewayOrderId
        )
    ) {

        throw new OrderException(
            'Invalid Razorpay order ID',
            400
        );
    }

    if (
        !is_string($gatewayPaymentId)
        || !preg_match(
            '/^pay_[a-zA-Z0-9]{1,90}$/',
            $gatewayPaymentId
        )
    ) {

        throw new OrderException(
            'Invalid Razorpay payment ID',
            400
        );
    }

    if (
        !is_string($signature)
        || !preg_match(
            '/^[a-fA-F0-9]{64}$/',
            $signature
        )
    ) {

        throw new OrderException(
            'Invalid Razorpay signature format',
            400
        );
    }

    $order = verifyCustomerPayment(
        $conn,
        (int) $user['id'],
        $orderId,
        $gatewayOrderId,
        $gatewayPaymentId,
        $signature
    );

    sendResponse(
        true,
        'Payment verified successfully',
        $order,
        200
    );

} catch (Throwable $e) {

    handleOrderError($e);
}