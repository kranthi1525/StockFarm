
<?php

require_once __DIR__ . '/delivery_service.php';


function validateHandoverStatus(
    array $delivery
): void {

    $validPickup =
        $delivery['fulfilment_method'] === 'pickup'
        && $delivery['delivery_status'] === 'ready_for_pickup';

    $validDelivery =
        $delivery['fulfilment_method'] === 'delivery'
        && $delivery['delivery_status'] === 'dispatched';

    if (!$validPickup && !$validDelivery) {

        throw new OrderException(
            'Order is not ready for handover',
            409
        );
    }
}


function getDeliveryOtp(
    mysqli $conn,
    int $deliveryId
): ?array {

    $stmt = $conn->prepare("
        SELECT *,
            (expires_at > UTC_TIMESTAMP()) AS is_valid
        FROM delivery_otps
        WHERE delivery_id = ?
        FOR UPDATE
    ");

    $stmt->bind_param("i", $deliveryId);
    $stmt->execute();

    $otp = $stmt->get_result()->fetch_assoc();

    $stmt->close();

    return $otp ?: null;
}


// CUSTOMER GENERATES OTP

function generateDeliveryOtp(
    mysqli $conn,
    int $customerId,
    int $orderId
): array {

    $order = getDeliveryOrder(
        $conn,
        $customerId,
        'customer',
        $orderId
    );

    $conn->begin_transaction();

    try {

        lockOrderListing(
            $conn,
            (int) $order['listing_id']
        );

        $order = getDeliveryOrder(
            $conn,
            $customerId,
            'customer',
            $orderId,
            true
        );

        validateDeliveryEligibility($order);

        $delivery = getOrderDelivery(
            $conn,
            $orderId,
            true
        );

        if (!$delivery) {
            throw new OrderException(
                'Delivery not found',
                404
            );
        }

        validateHandoverStatus($delivery);

        $deliveryId = (int) $delivery['id'];

        $existing = getDeliveryOtp(
            $conn,
            $deliveryId
        );

        if ($existing) {

            if ($existing['verified_at'] !== null) {
                throw new OrderException(
                    'Handover already verified',
                    409
                );
            }

            if ((int) $existing['is_valid'] === 1) {

                throw new OrderException(
                    'An OTP is already active. Wait until it expires.',
                    429
                );
            }
        }

        $otp = (string) random_int(
            100000,
            999999
        );

        $hash = password_hash(
            $otp,
            PASSWORD_DEFAULT
        );

        $stmt = $conn->prepare("
            INSERT INTO delivery_otps (
                delivery_id,
                otp_hash,
                failed_attempts,
                max_attempts,
                expires_at
            )

            VALUES (
                ?, ?, 0, 5,
                DATE_ADD(
                    UTC_TIMESTAMP(),
                    INTERVAL 10 MINUTE
                )
            )

            ON DUPLICATE KEY UPDATE

                otp_hash = VALUES(otp_hash),

                failed_attempts = 0,

                expires_at = VALUES(expires_at),

                updated_at = UTC_TIMESTAMP()
        ");

        $stmt->bind_param(
            "is",
            $deliveryId,
            $hash
        );

        $stmt->execute();
        $stmt->close();

        $conn->commit();

        return [
            'otp' => $otp,
            'expires_in' => 600
        ];

    } catch (Throwable $e) {

        $conn->rollback();

        throw $e;
    }
}


// FARMER VERIFIES OTP

function verifyDeliveryOtp(
    mysqli $conn,
    int $farmerId,
    int $orderId,
    string $otp
): array {

    if (!preg_match('/^[0-9]{6}$/D', $otp)) {

        throw new OrderException(
            'Enter a valid six-digit OTP'
        );
    }

    $order = getDeliveryOrder(
        $conn,
        $farmerId,
        'farmer',
        $orderId
    );

    $conn->begin_transaction();

    try {

        lockOrderListing(
            $conn,
            (int) $order['listing_id']
        );

        $order = getDeliveryOrder(
            $conn,
            $farmerId,
            'farmer',
            $orderId,
            true
        );

        $delivery = getOrderDelivery(
            $conn,
            $orderId,
            true
        );

        if (!$delivery) {
            throw new OrderException(
                'Delivery not found',
                404
            );
        }

        if (
            $order['order_status'] === 'completed'
            && $delivery['delivery_status'] === 'completed'
        ) {

            $conn->commit();

            return [
                'order_id' => $orderId,
                'order_status' => 'completed',
                'delivery_status' => 'completed'
            ];
        }

        validateDeliveryEligibility($order);

        validateHandoverStatus($delivery);

        $deliveryId = (int) $delivery['id'];

        $record = getDeliveryOtp(
            $conn,
            $deliveryId
        );

        if (
            !$record
            || (int) $record['is_valid'] !== 1
            || $record['verified_at'] !== null
        ) {

            throw new OrderException(
                'OTP unavailable or expired',
                409
            );
        }

        if (
            (int) $record['failed_attempts']
            >= (int) $record['max_attempts']
        ) {

            throw new OrderException(
                'Maximum OTP attempts reached. Wait for expiry.',
                429
            );
        }

        if (!password_verify(
            $otp,
            $record['otp_hash']
        )) {

            $stmt = $conn->prepare("
                UPDATE delivery_otps
                SET failed_attempts = failed_attempts + 1
                WHERE delivery_id = ?
            ");

            $stmt->bind_param("i", $deliveryId);

            $stmt->execute();
            $stmt->close();

            // Preserve the failed attempt.
            $conn->commit();

            return [
                'verified' => false
            ];
        }

        // Mark OTP as consumed.

        $stmt = $conn->prepare("
            UPDATE delivery_otps
            SET
                verified_at = UTC_TIMESTAMP(),
                verified_by = ?
            WHERE delivery_id = ?
        ");

        $stmt->bind_param(
            "ii",
            $farmerId,
            $deliveryId
        );

        $stmt->execute();
        $stmt->close();


        // Complete delivery.

        $stmt = $conn->prepare("
            UPDATE order_deliveries
            SET
                delivery_status = 'completed',
                completed_at = UTC_TIMESTAMP()
            WHERE id = ?
        ");

        $stmt->bind_param("i", $deliveryId);

        $stmt->execute();
        $stmt->close();


        // Complete original crop order.

        $stmt = $conn->prepare("
            UPDATE orders
            SET
                order_status = 'completed',
                completed_at = UTC_TIMESTAMP()
            WHERE id = ?
            AND order_status = 'confirmed'
            AND payment_status = 'paid'
            AND reservation_status = 'converted'
        ");

        $stmt->bind_param("i", $orderId);

        $stmt->execute();

        if ($stmt->affected_rows !== 1) {

            $stmt->close();

            throw new OrderException(
                'Order completion failed',
                409
            );
        }

        $stmt->close();

        $conn->commit();

        return [
            'verified' => true,
            'order_id' => $orderId,
            'order_status' => 'completed',
            'delivery_status' => 'completed'
        ];

    } catch (Throwable $e) {

        $conn->rollback();

        throw $e;
    }
}
