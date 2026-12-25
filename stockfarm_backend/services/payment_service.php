<?php

require_once __DIR__ . '/order_service.php';
require_once __DIR__ . '/razorpay_service.php';

function getPaymentOrder(
    mysqli $conn,
    int $customerId,
    int $orderId
): array {

    $query = "SELECT * FROM orders WHERE id = ? AND customer_id = ?";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "ii", $orderId, $customerId);

    mysqli_stmt_execute($stmt);

    $order = mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    );

    if(!$order){
        throw new OrderException(
            'Order not found',
            404
        );
    }

    return $order;
}


function getOrderPayment(
    mysqli $conn,
    int $orderId,
    bool $lock = true
): ?array {

    $query = "SELECT * FROM payments WHERE order_id = ? AND gateway = 'razorpay' AND payment_mode = 'test'";

    if($lock){ 
        $query .= " FOR UPDATE";
    }

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "i", $orderId);

    mysqli_stmt_execute($stmt);

    return mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    ) ?: null;

}

function buildPaymentResponse(
    array $order,
    array $payment
): array {

    return [
     'order_id' => (int) $order['id'],

        'order_number' => $order['order_number'],

        'payment_id' => (int) $payment['id'],

        'razorpay_order_id' => $payment['gateway_order_id'],

        'key_id' => RAZORPAY_KEY_ID,

        'amount' => (int) $payment['amount_paise'],

        'currency' => $payment['currency'],

        'payment_mode' => RAZORPAY_MODE,

        'payment_status' => $payment['payment_status']   
    ];
}

function createRazorpayPayment(
    mysqli $conn,
    int $customerId,
    int $orderId
): array {

    $order = getPaymentOrder(
        $conn,
        $customerId,
        $orderId
    );

    $listingId = (int) $order['listing_id'];

    $conn->begin_transaction();

    try{

        $listing = lockOrderListing(
            $conn,
            $listingId
        );

        $query = "SELECT *,
                (
                    reservation_expires_at
                    > UTC_TIMESTAMP()
                ) AS reservation_valid
            FROM orders
            WHERE id = ?
            AND customer_id = ?
            FOR UPDATE";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param($stmt,"ii", $orderId, $customerId);

        mysqli_stmt_execute($stmt);

        $order = mysqli_fetch_assoc(
            mysqli_stmt_get_result($stmt)
        );

        if(!$order){
            throw new OrderException(
                'Order not found',
                404
            );
        }

         if (
            $order['order_status'] !== 'pending_payment'
            || $order['payment_status'] !== 'pending'
            || $order['reservation_status'] !== 'reserved'
        ) {

            throw new OrderException(
                'Order is not eligible for payment',
                409
            );
        }

        if (!(bool) $order['reservation_valid']) {

            throw new OrderException(
                'Order reservation has expired',
                409
            );
        }

        validateOrderListing($listing);

        $existingPayment = getOrderPayment(
            $conn,
            $orderId,
            true
        );

        if($existingPayment){
            if ((int) $existingPayment['amount_paise'] !== (int) $order['payable_amount_paise']) {
                throw new OrderException('Payment amount mismatch', 409);
            }

            if(
                empty($existingPayment['gateway_order_id'])
            ) {

                throw new OrderException(
                    'payment initialization requires reconciliation',
                    409
                );
            }

            if (
                $existingPayment['payment_status']
                !== 'created'
            ) {

                throw new OrderException(
                    'Check existing payment status',
                    409
                );
            }

            $conn->commit();

            return buildPaymentResponse(
                $order,
                $existingPayment
            );
        }

        $amount = (int) $order['payable_amount_paise'];

        $currency = $order['currency'];

        $query = "INSERT INTO payments (
                order_id,
                gateway,
                payment_mode,
                amount_paise,
                currency,
                payment_status
            )
            VALUES (
                ?,
                'razorpay',
                'test',
                ?,
                ?,
                'created'
            )";
        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param($stmt, "iis", $orderId, $amount, $currency);

        mysqli_stmt_execute($stmt);

        $paymentId = (int) $conn->insert_id;

        $conn->commit();
    } catch(Throwable $e){
        $conn->rollback();
        throw $e;
    }

    // External API request is made outside
    // the database transaction.

    try {

        $gatewayOrder = razorpayRequest(
            'POST',
            '/orders',
            [
                'amount' => $amount,
                'currency' => $currency,
                'receipt' => $order['order_number'],
                'partial_payment' => false,
                'notes' => [
                    'stockfarm_order_id' =>
                        (string) $orderId
                ]
            ]
        );

        if (
            empty($gatewayOrder['id'])
            || ($gatewayOrder['entity'] ?? '') !== 'order'
            || (int) ($gatewayOrder['amount'] ?? 0) !== $amount
            || ($gatewayOrder['currency'] ?? '') !== $currency
        ) {

            throw new RuntimeException(
                'Invalid gateway order response'
            );
        }

        $gatewayOrderId = $gatewayOrder['id'];

        $stmt = $conn->prepare("
            UPDATE payments
            SET gateway_order_id = ?,
                failure_reason = NULL,
                updated_at = UTC_TIMESTAMP()
            WHERE id = ?
            AND gateway_order_id IS NULL
        ");

        $stmt->bind_param(
            "si",
            $gatewayOrderId,
            $paymentId
        );

        $stmt->execute();

        if ($stmt->affected_rows !== 1) {

            throw new RuntimeException(
                'Gateway order could not be linked'
            );
        }

        $payment = getOrderPayment(
            $conn,
            $orderId
        );

        return buildPaymentResponse(
            $order,
            $payment
        );

    } catch (Throwable $e) {

        error_log(
            'Payment initialization error for order '
            . $orderId . ': ' . $e->getMessage()
        );

        $reason = 'Gateway initialization requires reconciliation';

        $stmt = $conn->prepare("
            UPDATE payments
            SET failure_reason = ?
            WHERE id = ?
            AND gateway_order_id IS NULL
        ");

        $stmt->bind_param(
            "si",
            $reason,
            $paymentId
        );

        $stmt->execute();

        throw new OrderException(
            'Unable to initialize payment. Check payment status before retrying.',
            503
        );
    }
}

function verifyRazorpaySignature(
    string $gatewayOrderId,
    string $gatewayPaymentId,
    string $signature
): void {

    $payload = $gatewayOrderId . '|'. $gatewayPaymentId;

    $expectedSignature = hash_hmac(
        'sha256',
        $payload,
        RAZORPAY_KEY_SECRET
    );

    if(!hash_equals(
        $expectedSignature,
        $signature
    )) {
        throw new OrderException(
            'Invalid payment signature',
            400
        );
    }
}

function fetchVerifiedRazorpayPayment(
    array $payment,
    string $gatewayPaymentId
): array {

    $gatewayPayment = razorpayRequest(
        'GET',
        '/payments/' . rawurlencode($gatewayPaymentId)
    );

    if (
        ($gatewayPayment['id'] ?? '')
        !== $gatewayPaymentId
    ) {

        throw new OrderException(
            'Payment ID mismatch',
            409
        );
    }

    if (
        ($gatewayPayment['order_id'] ?? '')
        !== $payment['gateway_order_id']
    ) {

        throw new OrderException(
            'Gateway order mismatch',
            409
        );
    }

    if (
        (int) ($gatewayPayment['amount'] ?? 0)
        !== (int) $payment['amount_paise']
    ) {

        throw new OrderException(
            'Payment amount mismatch',
            409
        );
    }

    if (
        ($gatewayPayment['currency'] ?? '')
        !== $payment['currency']
    ) {

        throw new OrderException(
            'Payment currency mismatch',
            409
        );
    }

    if (
        ($gatewayPayment['status'] ?? '')
        !== 'captured'
        || ($gatewayPayment['captured'] ?? false)
        !== true
    ) {

        throw new OrderException(
            'Payment has not been captured yet',
            409
        );
    }

    if (
        (int) ($gatewayPayment['amount_refunded'] ?? 0)
        !== 0
    ) {

        throw new OrderException(
            'Payment requires refund reconciliation',
            409
        );
    }

    return $gatewayPayment;
}

function verifyCustomerPayment(
    mysqli $conn,
    int $customerId,
    int $orderId,
    string $gatewayOrderId,
    string $gatewayPaymentId,
    ?string $signature
): array {

    // Step 1: Verify order ownership.

    $order = getPaymentOrder(
        $conn,
        $customerId,
        $orderId
    );

    $payment = getOrderPayment(
        $conn,
        $orderId
    );

    if (
        !$payment
        || empty($payment['gateway_order_id'])
    ) {

        throw new OrderException(
            'Payment record not found',
            404
        );
    }

    if (
        $gatewayOrderId
        !== $payment['gateway_order_id']
    ) {

        throw new OrderException(
            'Invalid gateway order ID',
            400
        );
    }

    // Step 2: Verify the signature.

    $signatureVerified = $signature !== null;

    if ($signatureVerified) {

        verifyRazorpaySignature(
            $payment['gateway_order_id'],
            $gatewayPaymentId,
            $signature
        );
    }

    // Step 3: Fetch payment from Razorpay.

    $gatewayPayment = fetchVerifiedRazorpayPayment(
        $payment,
        $gatewayPaymentId
    );

    $listingId = (int) $order['listing_id'];

    $conn->begin_transaction();

    try {

        // Step 4: Lock listing first.

        $listing = lockOrderListing(
            $conn,
            $listingId
        );

        // Step 5: Lock the StockFarm order.

        $query = "
            SELECT *
            FROM orders
            WHERE id = ?
            AND customer_id = ?
            FOR UPDATE
        ";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param(
            $stmt,
            "ii",
            $orderId,
            $customerId
        );

        mysqli_stmt_execute($stmt);

        $order = mysqli_fetch_assoc(
            mysqli_stmt_get_result($stmt)
        );

        if (!$order) {

            throw new OrderException(
                'Order not found',
                404
            );
        }

        // Step 6: Lock payment record.

        $payment = getOrderPayment(
            $conn,
            $orderId,
            true
        );

        if (
            !$payment
            || $payment['gateway_order_id']
                !== $gatewayOrderId
            || (int) $payment['amount_paise']
                !== (int) $order['payable_amount_paise']
            || (int) $payment['amount_paise']
                !== (int) $gatewayPayment['amount']
            || $payment['currency']
                !== $order['currency']
            || $payment['currency']
                !== $gatewayPayment['currency']
        ) {

            throw new OrderException(
                'Payment record mismatch',
                409
            );
        }

        // Step 7: Prevent duplicate confirmation.

        if (
            $order['payment_status'] === 'paid'
            && $order['reservation_status'] === 'converted'
            && $payment['payment_status'] === 'captured'
            && $payment['gateway_payment_id']
                === $gatewayPaymentId
        ) {

            $result = getCustomerOrder(
                $conn,
                $customerId,
                $orderId
            );

            $conn->commit();

            return $result;
        }

        // Step 8: Validate order state.

        if (
            $order['order_status'] !== 'pending_payment'
            || $order['payment_status'] !== 'pending'
            || $order['reservation_status'] !== 'reserved'
        ) {

            throw new OrderException(
                'Order requires payment reconciliation',
                409
            );
        }

        if (!in_array(
            $payment['payment_status'],
            ['created', 'authorized'],
            true
        )) {

            throw new OrderException(
                'Invalid local payment status',
                409
            );
        }

        if (
            !empty($payment['gateway_payment_id'])
            && $payment['gateway_payment_id']
                !== $gatewayPaymentId
        ) {

            throw new OrderException(
                'Different payment already linked',
                409
            );
        }

        $shares = (int) $order['shares'];

        $paymentId = (int) $payment['id'];

        $paymentMethod =
            $gatewayPayment['method'] ?? 'unknown';

        // Step 9: Update payment record.

        $query = "
            UPDATE payments
            SET
                gateway_payment_id = ?,
                payment_method = ?,
                payment_status = 'captured',
                signature_verified = GREATEST(signature_verified, ?),
                failure_reason = NULL,
                verified_at = UTC_TIMESTAMP(),
                paid_at = UTC_TIMESTAMP(),
                updated_at = UTC_TIMESTAMP()
            WHERE id = ?
        ";

        $stmt = mysqli_prepare($conn, $query);

        $signatureFlag = $signatureVerified ? 1 : 0;

        mysqli_stmt_bind_param(
            $stmt,
            "ssii",
            $gatewayPaymentId,
            $paymentMethod,
            $signatureFlag,
            $paymentId
        );

        mysqli_stmt_execute($stmt);

        if ($stmt->affected_rows !== 1) {

            throw new RuntimeException(
                'Payment update failed'
            );
        }

        // Step 10: Convert reserved shares
        // into sold shares.

        $query = "
            UPDATE crop_listings
            SET
                reserved_shares = reserved_shares - ?,
                sold_shares = sold_shares + ?,
                updated_at = UTC_TIMESTAMP()
            WHERE id = ?
            AND reserved_shares >= ?
        ";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param(
            $stmt,
            "iiii",
            $shares,
            $shares,
            $listingId,
            $shares
        );

        mysqli_stmt_execute($stmt);

        if ($stmt->affected_rows !== 1) {

            throw new RuntimeException(
                'Share inventory conversion failed'
            );
        }

        // Step 11: Confirm the StockFarm order.

        $query = "
            UPDATE orders
            SET
                order_status = 'confirmed',
                payment_status = 'paid',
                reservation_status = 'converted',
                confirmed_at = UTC_TIMESTAMP(),
                updated_at = UTC_TIMESTAMP()
            WHERE id = ?
            AND order_status = 'pending_payment'
            AND payment_status = 'pending'
            AND reservation_status = 'reserved'
        ";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param(
            $stmt,
            "i",
            $orderId
        );

        mysqli_stmt_execute($stmt);

        if ($stmt->affected_rows !== 1) {

            throw new RuntimeException(
                'Order confirmation failed'
            );
        }

        // Step 12: Fetch updated order.

        $result = getCustomerOrder(
            $conn,
            $customerId,
            $orderId
        );

        $conn->commit();

        return $result;

    } catch (Throwable $e) {

        $conn->rollback();

        throw $e;
    }
}

function reconcileCustomerPayment(
    mysqli $conn,
    int $customerId,
    int $orderId
): array {

    // verify the customer ownership

    $order = getPaymentOrder(
        $conn,
        $customerId,
        $orderId
    );

    $payment = getOrderPayment(
        $conn,
        $orderId
    );

    // payment already confirmed 

    if(
        $order['payment_status'] === 'paid' 
        && $order['reservation_status'] === 'converted'
    ) {

        return [
            'status' => 'paid',
            'message' => 'Payment already confirmed',
            'order' => getCustomerOrder(
                $conn,
                $customerId,
                $orderId
            )
        ];
    }

    // payment not initialized 


    if(!$payment) {

        return [
            'status' => 'not_initialized',
            'message' => 'Payment has not been initialized',
            'order' => getCustomerOrder(
                $conn,
                $customerId,
                $orderId
            )
        ];
    }

    // gateway initialization was interrupted 

    if(empty($payment['gateway_order_id'])){

        return [
            'status' => 'reconciliation_required',
            'message' => 'Gateway order requires reconciliation',
            'order' => getCustomerOrder(
                $conn,
                $customerId,
                $orderId
            )
        ];
    }

    $gatewayOrderId = $payment['gateway_order_id'];

    // fetch gateway order 

    $gatewayOrder = razorpayRequest(
        'GET',
        '/orders/' . rawurlencode($gatewayOrderId)
    );

    // validate the gateway order 

    if(
        ($gatewayOrder['id'] ?? '') !== $gatewayOrderId ||
        (int)($gatewayOrder['amount'] ?? 0) !== (int)$order['payable_amount_paise'] ||
        ($gatewayOrder['currency'] ?? '') !== $order['currency']
    ){

        throw new OrderException(
            'Gateway orders details mismatch',
            409
        );
    }

    // fetch payments associated with this order 

    $gatewayPayment = razorpayRequest(
        'GET',
        '/orders/' . rawurlencode($gatewayOrderId) . '/payments'
    );

    $items = $gatewayPayment['items'] ?? null;

    if(!is_array($items)){

        throw new OrderException(
            'Invalid pateway payment collection'
        );
    }

    $capturedPayments = [];

    $hasAuthorizedPayment = false;

    $hasFailedPayment = false;

    foreach ($items as $item){

        $status = $item['status'] ?? '';

        if($status === 'captured'){
            $capturedPayments[] = $item;
        }elseif ($status === 'authorized'){

            $hasAuthorizedPayment = true;

        } elseif ($status === 'failed') {

            $hasFailedPayment = true;

        }

    }

    // more thanone captured payment requires investigation rathen than automatic processing 

    if(count($capturedPayments) > 1){

        throw new OrderException(
            'Multiple captured payments require reconciliation',
            409
        );
    }

    // captured payment found 

    if(count($capturedPayments) === 1){

        $capturedPayment = $capturedPayments[0];

        $gatewayPaymentId = $capturedPayment['id'] ?? '';

        if (
            !is_string($gatewayPaymentId)
            || !preg_match(
                '/^pay_[a-zA-Z0-9]{1,90}$/',
                $gatewayPaymentId
            )
        ) {

            throw new RuntimeException(
                'Invalid gateway payment ID'
            );
        }


        $confirmedOrder = verifyCustomerPayment(
            $conn,
            $customerId,
            $orderId,
            $gatewayOrderId,
            $gatewayPaymentId,
            null
        );

        return [
            'status' => 'paid',
            'message' => 'Payment successfully reconciled',
            'order' => $confirmedOrder
        ];
    }

    // Payment authorized but not captured.

    if ($hasAuthorizedPayment) {

        return [
            'status' => 'authorized',
            'message' => 'Waiting for payment capture',
            'order' => getCustomerOrder(
                $conn,
                $customerId,
                $orderId
            )
        ];
    }

    // Gateway says paid but no captured payment
    // was found in the returned collection.

    if (($gatewayOrder['status'] ?? '') === 'paid') {

        return [
            'status' => 'reconciliation_required',
            'message' => 'Payment requires further verification',
            'order' => getCustomerOrder(
                $conn,
                $customerId,
                $orderId
            )
        ];
    }

    // Failed attempt does not necessarily mean
    // that the entire gateway order has failed.

    if ($hasFailedPayment) {

        return [
            'status' => 'attempt_failed',
            'message' => 'Previous payment attempt failed',
            'order' => getCustomerOrder(
                $conn,
                $customerId,
                $orderId
            )
        ];
    }

    return [
        'status' => 'pending',
        'message' => 'Waiting for payment',
        'order' => getCustomerOrder(
            $conn,
            $customerId,
            $orderId
        )
    ];
}