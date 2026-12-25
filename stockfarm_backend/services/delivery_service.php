<?php

require_once __DIR__ . '/order_service.php';

function getDeliveryOrder(
    mysqli $conn,
    int $userId,
    string $role,
    int $orderId,
    bool $lock = false
): array {

    $query = "
        SELECT
            o.id AS order_id,
            o.customer_id,
            o.listing_id,
            o.order_number,
            o.actual_quantity_kg,
            o.order_status,
            o.payment_status,
            o.reservation_status,

            c.crop_name,
            c.crop_variety,
            c.cultivation_status,

            f.farm_name,
            f.village AS farm_village,
            f.district AS farm_district,
            f.state AS farm_state,
            f.pincode AS farm_pincode,

            fp.user_id AS farmer_user_id

        FROM orders o

        INNER JOIN crop_listings cl
            ON cl.id = o.listing_id

        INNER JOIN crops c
            ON c.id = cl.crop_id

        INNER JOIN farms f
            ON f.id = c.farm_id

        INNER JOIN farmer_profiles fp
            ON fp.id = f.farmer_id

        WHERE o.id = ?
    ";

    if ($role === 'customer') {

        $query .= " AND o.customer_id = ?";

    } elseif ($role === 'farmer') {

        $query .= " AND fp.user_id = ?";

    } else {

        throw new OrderException(
            'Access denied',
            403
        );
    }

    if ($lock) {
        $query .= " FOR UPDATE";
    }

    $stmt = $conn->prepare($query);

    $stmt->bind_param(
        "ii",
        $orderId,
        $userId
    );

    $stmt->execute();

    $order = $stmt
        ->get_result()
        ->fetch_assoc();

    $stmt->close();

    if (!$order) {

        throw new OrderException(
            'Order not found',
            404
        );
    }

    return $order;
}


function validateDeliveryEligibility(
    array $order
): void {

    if (
        $order['order_status'] !== 'confirmed'
        || $order['payment_status'] !== 'paid'
        || $order['reservation_status'] !== 'converted'
    ) {

        throw new OrderException(
            'Order is not eligible for delivery',
            409
        );
    }

    if (
        $order['cultivation_status'] !== 'harvested'
        || $order['actual_quantity_kg'] === null
        || (float) $order['actual_quantity_kg'] <= 0
    ) {

        throw new OrderException(
            'Verified harvest allocation is unavailable',
            409
        );
    }
}


function getOrderDelivery(
    mysqli $conn,
    int $orderId,
    bool $lock = false
): ?array {

    $query = "
        SELECT *
        FROM order_deliveries
        WHERE order_id = ?
    ";

    if ($lock) {
        $query .= " FOR UPDATE";
    }

    $stmt = $conn->prepare($query);

    $stmt->bind_param("i", $orderId);

    $stmt->execute();

    $delivery = $stmt
        ->get_result()
        ->fetch_assoc();

    $stmt->close();

    return $delivery ?: null;
}


function requireDeliveryText(
    $value,
    string $field,
    int $minimum,
    int $maximum
): string {

    if (!is_string($value)) {

        throw new OrderException(
            'Invalid ' . $field
        );
    }

    $value = trim($value);

    if (
        strlen($value) < $minimum
        || strlen($value) > $maximum
    ) {

        throw new OrderException(
            'Invalid ' . $field
        );
    }

    return $value;
}

function selectOrderFulfilment(
    mysqli $conn,
    int $customerId,
    int $orderId,
    array $data
): array {

    $method = $data['fulfilment_method'] ?? '';

    if (!in_array(
        $method,
        ['pickup', 'delivery'],
        true
    )) {

        throw new OrderException(
            'Invalid fulfilment method'
        );
    }

    $recipientName = null;
    $recipientPhone = null;
    $address = null;
    $village = null;
    $district = null;
    $state = null;
    $pincode = null;
    $pickupDate = null;
    $deliveryCharge = null;

    if ($method === 'pickup') {

        $pickupDate = requireDeliveryText(
            $data['preferred_pickup_date'] ?? null,
            'pickup date',
            10,
            10
        );

        $timezone = new DateTimeZone(
            'Asia/Kolkata'
        );

        $date = DateTimeImmutable::createFromFormat(
            '!Y-m-d',
            $pickupDate,
            $timezone
        );

        $today = new DateTimeImmutable(
            'today',
            $timezone
        );

        if (
            !$date
            || $date->format('Y-m-d') !== $pickupDate
            || $date < $today
        ) {

            throw new OrderException(
                'Invalid pickup date'
            );
        }

        $status = 'pickup_requested';

        $deliveryCharge = 0;

    } else {

        $recipientName = requireDeliveryText(
            $data['recipient_name'] ?? null,
            'recipient name',
            2,
            150
        );

        $recipientPhone = requireDeliveryText(
            $data['recipient_phone'] ?? null,
            'mobile number',
            10,
            10
        );

        if (!preg_match(
            '/^[6-9][0-9]{9}$/D',
            $recipientPhone
        )) {

            throw new OrderException(
                'Invalid mobile number'
            );
        }

        $address = requireDeliveryText(
            $data['address_line'] ?? null,
            'delivery address',
            5,
            1000
        );

        $village = requireDeliveryText(
            $data['village'] ?? null,
            'village or city',
            2,
            100
        );

        $district = requireDeliveryText(
            $data['district'] ?? null,
            'district',
            2,
            100
        );

        $state = requireDeliveryText(
            $data['state'] ?? null,
            'state',
            2,
            100
        );

        $pincode = $data['pincode'] ?? '';

        if (
            !is_string($pincode)
            || !preg_match(
                '/^[1-9][0-9]{5}$/D',
                $pincode
            )
        ) {

            throw new OrderException(
                'Invalid PIN code'
            );
        }

        $status = 'quotation_pending';
    }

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

        $existing = getOrderDelivery(
            $conn,
            $orderId,
            true
        );

        if ($existing) {

            // Only allow changes before acceptance
            // or farmer preparation.

            if (!in_array(
                $existing['delivery_status'],
                [
                    'quotation_pending',
                    'quotation_received',
                    'pickup_requested'
                ],
                true
            )) {

                throw new OrderException(
                    'Fulfilment method cannot be changed now',
                    409
                );
            }

            // Prevent changes if payment exists.

            $deliveryId = (int) $existing['id'];

            $stmt = $conn->prepare("
                SELECT id
                FROM delivery_payments
                WHERE delivery_id = ?
                LIMIT 1
                FOR UPDATE
            ");

            $stmt->bind_param(
                "i",
                $deliveryId
            );

            $stmt->execute();

            $payment = $stmt
                ->get_result()
                ->fetch_assoc();

            $stmt->close();

            if ($payment) {

                throw new OrderException(
                    'Delivery payment requires reconciliation',
                    409
                );
            }
        }

        $stmt = $conn->prepare("
            INSERT INTO order_deliveries (
                order_id,
                fulfilment_method,
                recipient_name,
                recipient_phone,
                address_line,
                village,
                district,
                state,
                pincode,
                preferred_pickup_date,
                delivery_charge_paise,
                delivery_status
            )

            VALUES (
                ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?
            )

            ON DUPLICATE KEY UPDATE

                fulfilment_method =
                    VALUES(fulfilment_method),

                recipient_name =
                    VALUES(recipient_name),

                recipient_phone =
                    VALUES(recipient_phone),

                address_line =
                    VALUES(address_line),

                village = VALUES(village),

                district = VALUES(district),

                state = VALUES(state),

                pincode = VALUES(pincode),

                preferred_pickup_date =
                    VALUES(preferred_pickup_date),

                delivery_charge_paise =
                    VALUES(delivery_charge_paise),

                delivery_status =
                    VALUES(delivery_status),

                delivery_distance_km = NULL,

                quotation_remarks = NULL,

                quotation_created_at = NULL,

                quotation_accepted_at = NULL,

                scheduled_pickup_at = NULL,

                quotation_version =
                    quotation_version + 1,

                updated_at = UTC_TIMESTAMP()
        ");

        $stmt->bind_param(
            "isssssssssis",
            $orderId,
            $method,
            $recipientName,
            $recipientPhone,
            $address,
            $village,
            $district,
            $state,
            $pincode,
            $pickupDate,
            $deliveryCharge,
            $status
        );

        $stmt->execute();

        $stmt->close();

        $delivery = getOrderDelivery(
            $conn,
            $orderId
        );

        $conn->commit();

        return $delivery;

    } catch (Throwable $e) {

        $conn->rollback();

        throw $e;
    }
}

function getDeliveryDetails(
    mysqli $conn,
    int $userId,
    string $role,
    int $orderId
): array {

    $order = getDeliveryOrder(
        $conn,
        $userId,
        $role,
        $orderId
    );

    $delivery = getOrderDelivery(
        $conn,
        $orderId
    );

    $order['order_id'] =
        (int) $order['order_id'];

    $order['actual_quantity_kg'] =
        $order['actual_quantity_kg'] !== null
            ? (float) $order['actual_quantity_kg']
            : null;

    $eligible =
        $order['order_status'] === 'confirmed'
        && $order['payment_status'] === 'paid'
        && $order['reservation_status'] === 'converted'
        && $order['cultivation_status'] === 'harvested'
        && $order['actual_quantity_kg'] !== null
        && $order['actual_quantity_kg'] > 0;

    if ($delivery) {

        $delivery['id'] =
            (int) $delivery['id'];

        $delivery['order_id'] =
            (int) $delivery['order_id'];

        $delivery['quotation_version'] =
            (int) $delivery['quotation_version'];

        $delivery['delivery_charge_paise'] =
            $delivery['delivery_charge_paise'] !== null
                ? (int) $delivery['delivery_charge_paise']
                : null;

        $delivery['delivery_charge'] =
            $delivery['delivery_charge_paise'] !== null
                ? $delivery['delivery_charge_paise'] / 100
                : null;

        $delivery['delivery_distance_km'] =
            $delivery['delivery_distance_km'] !== null
                ? (float) $delivery['delivery_distance_km']
                : null;
    }

    return [

        'order' => $order,

        'delivery' => $delivery,

        'delivery_status' =>
            $delivery['delivery_status']
                ?? 'awaiting_selection',

        'can_select_fulfilment' =>
            $role === 'customer'
            && $eligible
            && (
                !$delivery
                || in_array(
                    $delivery['delivery_status'],
                    [
                        'quotation_pending',
                        'quotation_received',
                        'pickup_requested'
                    ],
                    true
                )
            ),

        'can_submit_quotation' =>
            $role === 'farmer'
            && $eligible
            && $delivery !== null
            && $delivery['fulfilment_method'] === 'delivery'
            && in_array(
                $delivery['delivery_status'],
                [
                    'quotation_pending',
                    'quotation_received'
                ],
                true
            ),

        'can_accept_quotation' =>
            $role === 'customer'
            && $eligible
            && $delivery !== null
            && $delivery['delivery_status']
                === 'quotation_received',

        'can_confirm_pickup' =>
            $role === 'farmer'
            && $eligible
            && $delivery !== null
            && $delivery['fulfilment_method'] === 'pickup'
            && $delivery['delivery_status'] === 'pickup_requested',

        'can_mark_ready' =>
            $role === 'farmer'
            && $eligible
            && $delivery !== null
            && $delivery['fulfilment_method'] === 'pickup'
            && $delivery['delivery_status'] === 'preparing'
            && $delivery['scheduled_pickup_at'] !== null,

        'can_dispatch' =>
            $role === 'farmer'
            && $eligible
            && $delivery !== null
            && $delivery['fulfilment_method'] === 'delivery'
            && $delivery['delivery_status'] === 'preparing'
            ];
}

function submitDeliveryQuotation(
    mysqli $conn,
    int $farmerId,
    int $orderId,
    array $data
): array {

    $chargePaise = requireOrderPositiveInteger(
        $data['delivery_charge_paise'] ?? null,
        'delivery charge'
    );

    $distance = $data['delivery_distance_km']
        ?? null;

    if (
        !is_numeric($distance)
        || !is_finite((float) $distance)
        || (float) $distance <= 0
        || (float) $distance > 99999999
    ) {

        throw new OrderException(
            'Invalid delivery distance'
        );
    }

    $distance = round(
        (float) $distance,
        2
    );

    if ($distance <= 0) {

        throw new OrderException(
            'Invalid delivery distance'
        );
    }

    $remarks = requireDeliveryText(
        $data['quotation_remarks'] ?? null,
        'quotation remarks',
        5,
        1000
    );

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

        validateDeliveryEligibility($order);

        $delivery = getOrderDelivery(
            $conn,
            $orderId,
            true
        );

        if (
            !$delivery
            || $delivery['fulfilment_method'] !== 'delivery'
            || !in_array(
                $delivery['delivery_status'],
                [
                    'quotation_pending',
                    'quotation_received'
                ],
                true
            )
        ) {

            throw new OrderException(
                'Quotation cannot be submitted',
                409
            );
        }

        $deliveryId = (int) $delivery['id'];

        $stmt = $conn->prepare("
            UPDATE order_deliveries

            SET
                delivery_charge_paise = ?,

                delivery_distance_km = ?,

                quotation_remarks = ?,

                quotation_version =
                    quotation_version + 1,

                quotation_created_at =
                    UTC_TIMESTAMP(),

                quotation_accepted_at = NULL,

                delivery_status =
                    'quotation_received',

                updated_at = UTC_TIMESTAMP()

            WHERE id = ?
        ");

        $stmt->bind_param(
            "idsi",
            $chargePaise,
            $distance,
            $remarks,
            $deliveryId
        );

        $stmt->execute();

        $stmt->close();

        $result = getOrderDelivery(
            $conn,
            $orderId
        );

        $conn->commit();

        return $result;

    } catch (Throwable $e) {

        $conn->rollback();

        throw $e;
    }
}



function acceptDeliveryQuotation(
    mysqli $conn,
    int $customerId,
    int $orderId,
    array $data
): array {

    $expectedCharge = requireOrderPositiveInteger(
        $data['expected_charge_paise'] ?? null,
        'expected delivery charge'
    );

    $expectedVersion = requireOrderPositiveInteger(
        $data['quotation_version'] ?? null,
        'quotation version'
    );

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

        if (
            !$delivery
            || $delivery['fulfilment_method'] !== 'delivery'
        ) {

            throw new OrderException(
                'Delivery quotation unavailable',
                409
            );
        }

        if (
            (int) $delivery['quotation_version']
                !== $expectedVersion
            || (int) $delivery['delivery_charge_paise']
                !== $expectedCharge
        ) {

            throw new OrderException(
                'Quotation has changed. Please review again.',
                409
            );
        }

        // Repeated acceptance is safe.

        if (
            $delivery['delivery_status']
                === 'preparing'
        ) {

            $conn->commit();

            return $delivery;
        }

        if (
            $delivery['delivery_status']
                !== 'quotation_received'
        ) {

            throw new OrderException(
                'Quotation cannot be accepted',
                409
            );
        }

        $deliveryId = (int) $delivery['id'];

        $stmt = $conn->prepare("
            UPDATE order_deliveries

            SET delivery_status =
                    'preparing',

                quotation_accepted_at =
                    UTC_TIMESTAMP(),

                updated_at =
                    UTC_TIMESTAMP()

            WHERE id = ?
        ");

        $stmt->bind_param(
            "i",
            $deliveryId
        );

        $stmt->execute();

        $stmt->close();

        $result = getOrderDelivery(
            $conn,
            $orderId
        );

        $conn->commit();

        return $result;

    } catch (Throwable $e) {

        $conn->rollback();

        throw $e;
    }
}


function hasCapturedDeliveryPayment(
    mysqli $conn,
    array $delivery
): bool {

    $deliveryId = (int) $delivery['id'];

    $version = (int) $delivery['quotation_version'];

    $amount = (int) $delivery['delivery_charge_paise'];

    if ($amount <= 0) {
        return false;
    }

    $stmt = $conn->prepare("
        SELECT id
        FROM delivery_payments

        WHERE delivery_id = ?
        AND quotation_version = ?
        AND amount_paise = ?
        AND currency = 'INR'
        AND gateway = 'razorpay'
        AND payment_mode = 'test'
        AND payment_status = 'captured'
        AND gateway_payment_id IS NOT NULL
        AND verified_at IS NOT NULL

        LIMIT 1
        FOR UPDATE
    ");

    $stmt->bind_param(
        "iii",
        $deliveryId,
        $version,
        $amount
    );

    $stmt->execute();

    $payment = $stmt
        ->get_result()
        ->fetch_assoc();

    $stmt->close();

    return $payment !== null;
}

function confirmPickupSchedule(
    mysqli $conn,
    int $farmerId,
    int $orderId,
    array $data
): array {

    $schedule = requireDeliveryText(
        $data['scheduled_pickup_at'] ?? null,
        'pickup schedule',
        19,
        19
    );

    $timezone = new DateTimeZone(
        'Asia/Kolkata'
    );

    $date = DateTimeImmutable::createFromFormat(
        '!Y-m-d H:i:s',
        $schedule,
        $timezone
    );

    $now = new DateTimeImmutable(
        'now',
        $timezone
    );

    if (
        !$date
        || $date->format('Y-m-d H:i:s') !== $schedule
        || $date <= $now
    ) {

        throw new OrderException(
            'Pickup schedule must be in the future'
        );
    }

    // Store all timestamps in UTC.

    $scheduleUtc = $date
        ->setTimezone(new DateTimeZone('UTC'))
        ->format('Y-m-d H:i:s');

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

        validateDeliveryEligibility($order);

        $delivery = getOrderDelivery(
            $conn,
            $orderId,
            true
        );

        if (
            !$delivery
            || $delivery['fulfilment_method'] !== 'pickup'
            || $delivery['delivery_status'] !== 'pickup_requested'
        ) {

            throw new OrderException(
                'Pickup request is unavailable',
                409
            );
        }

        if (
            $date->format('Y-m-d')
            !== $delivery['preferred_pickup_date']
        ) {

            throw new OrderException(
                'Schedule must match the customer preferred pickup date',
                409
            );
        }

        $deliveryId = (int) $delivery['id'];

        $stmt = $conn->prepare("
            UPDATE order_deliveries

            SET
                scheduled_pickup_at = ?,

                delivery_status = 'preparing',

                updated_at = UTC_TIMESTAMP()

            WHERE id = ?
        ");

        $stmt->bind_param(
            "si",
            $scheduleUtc,
            $deliveryId
        );

        $stmt->execute();

        $stmt->close();

        $result = getOrderDelivery(
            $conn,
            $orderId
        );

        $conn->commit();

        return $result;

    } catch (Throwable $e) {

        $conn->rollback();

        throw $e;
    }
}

function markPickupReady(
    mysqli $conn,
    int $farmerId,
    int $orderId
): array {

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

        validateDeliveryEligibility($order);

        $delivery = getOrderDelivery(
            $conn,
            $orderId,
            true
        );

        if (
            !$delivery
            || $delivery['fulfilment_method'] !== 'pickup'
        ) {

            throw new OrderException(
                'Pickup request not found',
                404
            );
        }

        // Repeated requests are safe.

        if (
            $delivery['delivery_status']
            === 'ready_for_pickup'
        ) {

            $conn->commit();

            return $delivery;
        }

        if (
            $delivery['delivery_status'] !== 'preparing'
            || $delivery['scheduled_pickup_at'] === null
        ) {

            throw new OrderException(
                'Confirm the pickup schedule first',
                409
            );
        }

        $deliveryId = (int) $delivery['id'];

        $stmt = $conn->prepare("
            UPDATE order_deliveries

            SET
                delivery_status = 'ready_for_pickup',

                updated_at = UTC_TIMESTAMP()

            WHERE id = ?
        ");

        $stmt->bind_param(
            "i",
            $deliveryId
        );

        $stmt->execute();

        $stmt->close();

        $result = getOrderDelivery(
            $conn,
            $orderId
        );

        $conn->commit();

        return $result;

    } catch (Throwable $e) {

        $conn->rollback();

        throw $e;
    }
}

function dispatchHomeDelivery(
    mysqli $conn,
    int $farmerId,
    int $orderId,
    array $data
): array {

    $trackingReference = requireDeliveryText(
        $data['tracking_reference'] ?? null,
        'transportation reference',
        3,
        150
    );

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

        validateDeliveryEligibility($order);

        $delivery = getOrderDelivery(
            $conn,
            $orderId,
            true
        );

        if (
            !$delivery
            || $delivery['fulfilment_method'] !== 'delivery'
        ) {

            throw new OrderException(
                'Home delivery request not found',
                404
            );
        }

        if (
            $delivery['delivery_status']
            === 'dispatched'
        ) {

            $conn->commit();

            return $delivery;
        }

        if (
            $delivery['delivery_status']
            !== 'preparing'
        ) {

            throw new OrderException(
                'Order is not ready for dispatch',
                409
            );
        }

       
        $deliveryId = (int) $delivery['id'];

        $stmt = $conn->prepare("
            UPDATE order_deliveries

            SET
                tracking_reference = ?,

                delivery_status = 'dispatched',

                dispatched_at = UTC_TIMESTAMP(),

                updated_at = UTC_TIMESTAMP()

            WHERE id = ?
        ");

        $stmt->bind_param(
            "si",
            $trackingReference,
            $deliveryId
        );

        $stmt->execute();

        $stmt->close();

        $result = getOrderDelivery(
            $conn,
            $orderId
        );

        $conn->commit();

        return $result;

    } catch (Throwable $e) {

        $conn->rollback();

        throw $e;
    }
}