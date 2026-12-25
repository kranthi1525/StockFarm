<?php
class OrderException extends RuntimeException
{
    private int $httpStatus = 400;

    public function __construct(
        string $message,
        int $httpStatus = 400
    ) {
        parent::__construct($message);

        $this->httpStatus = $httpStatus;
    }

    public function getHttpStatus(): int
    {
        return $this->httpStatus;
    }
}

// common order helpers 


function requireOrderPositiveInteger($value, string $field): int {

    $number = filter_var(
        $value,
        FILTER_VALIDATE_INT,
        ['options' => ['min_range' => 1]]
    );

    if($number === false) {
        throw new OrderException("Invalid " . $field);
    }

    return $number;
}


function generateOrderNumber(): string{

    return 'SFORD-'
        .gmdate('Ymd'). '-' . strtoupper(bin2hex(random_bytes(8)));
}

function decimalPriceToPaise(string $price): int{

    if (!preg_match('/^\d+(\.\d{1,2})?$/', $price)) {
        throw new OrderException(
            'Invalid listing price',
            500
        );
    }

    $parts = explode('.', $price);

    $rupees = (int) $parts[0];

    $paise = isset($parts[1]) ? (int) str_pad($parts[1], 2, '0') : 0;

    return ($rupees * 100) + $paise;
}


function validateOrderRequest(array $data): array{

    $listingId = requireOrderPositiveInteger(
        $data['listing_id'] ?? null,
        'listing ID'
    );

    $shares = requireOrderPositiveInteger(
        $data['shares'] ?? null,
        'share quantity'
    );

    if($shares > 100){
        throw new OrderException(
            'Share quantity cannot exceed 100'
        );
    }

    $expectedPricePaise = requireOrderPositiveInteger(
        $data['expected_price_per_share_paise'] ?? null,
        'expected price'
    );

    $idempotencyKey = $data['idempotency_key'] ?? '';

    error_log(
        'Idempotency key type: ' . gettype($idempotencyKey)
    );

    error_log(
        'Idempotency key length: ' .
        (is_string($idempotencyKey)
            ? strlen($idempotencyKey)
            : 'Not a string')
    );

    error_log(
        'Received request fields: ' .
        implode(', ', array_keys($data))
    );

    if (
        !is_string($idempotencyKey)
        || !preg_match(
            '/^[a-zA-Z0-9_-]{16,64}$/D',
            $idempotencyKey
        )
    ) {
        throw new OrderException(
            'Invalid idempotency key',
            400
        );
    }

    if(($data['agreement_accepted'] ?? false) != true) {
        throw new OrderException(
            'you must accept the purchase agreement'
        );
    }

    $agreementVersion = $data['agreement_version'] ?? '';

    if(!is_string($agreementVersion)){
        throw new OrderException(
            'Invalid agreement version'
        );
    }

    return [
        'listing_id' => $listingId,
        'shares' => $shares,
        'expected_price_per_share_paise' => $expectedPricePaise,
        'idempotency_key' => $idempotencyKey,
        'agreement_version' => $agreementVersion
    ];
}

// lock customer 


function lockOrderCustomer(
    mysqli $conn,
    int $customerId
): void {

    $query = "SELECT id FROM users WHERE id = ? AND role = 'customer' AND status = 'active' FOR UPDATE";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "i", $customerId);

    mysqli_stmt_execute($stmt);

    $customer = mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    );

    mysqli_stmt_close($stmt);

    if(!$customer){
        throw new OrderException(
            'Customer account is unavailable ',
            403
        );
    }
}

function findExistingOrderRequest(
    mysqli $conn,
    int $customerId,
    string $idempotencyKey
): ?array {

    $query = "SELECT 
                o.*,
                oa.agreement_version
                FROM orders o
                INNER JOIN order_agreements oa
                    ON oa.order_id = o.id
                WHERE o.customer_id = ? 
                AND o.idempotency_key = ?
                LIMIT 1
                ";
    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "is", $customerId, $idempotencyKey);

    mysqli_stmt_execute($stmt);

    $order = mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    );

    mysqli_stmt_close($stmt);

    return $order ?: null;
}

function lockOrderListing(
    mysqli $conn,
    int $listingId
): array {

    $query = " SELECT
            cl.id AS listing_id,
            cl.crop_id,
            cl.listing_title,
            cl.total_shares,
            cl.sold_shares,
            cl.reserved_shares,
            cl.available_shares,
            cl.price_per_share,
            cl.currency,
            cl.purchase_deadline,
            cl.verification_status,
            cl.listing_status,

            c.crop_name,
            c.expected_yield_kg,
            c.expected_harvest_date,
            c.cultivation_status,
            c.is_active AS crop_active,

            f.is_active AS farm_active,
            f.verification_status AS farm_verification,

            fp.verification_status AS farmer_verification,

            u.status AS farmer_account_status

        FROM crop_listings cl

        INNER JOIN crops c
            ON c.id = cl.crop_id

        INNER JOIN farms f
            ON f.id = c.farm_id

        INNER JOIN farmer_profiles fp
            ON fp.id = f.farmer_id

        INNER JOIN users u
            ON u.id = fp.user_id

        WHERE cl.id = ?

        FOR UPDATE";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "i", $listingId);

    mysqli_stmt_execute($stmt);

    $listing = mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    );

    mysqli_stmt_close($stmt);

    if(!$listing){
        throw new OrderException(
            'Crop listing not founf',
            404
        );
    }

    return $listing;
}


function validateOrderListing(array $listing): void
{
    if (
        $listing['verification_status'] !== 'approved'
        || $listing['listing_status'] !== 'published'
    ) {
        throw new OrderException(
            'This listing is not available for purchase',
            409
        );
    }

    if (
        (int) $listing['crop_active'] !== 1
        || (int) $listing['farm_active'] !== 1
    ) {
        throw new OrderException(
            'Crop or farm is inactive',
            409
        );
    }

    if (
        $listing['farm_verification'] !== 'approved'
        || $listing['farmer_verification'] !== 'verified'
        || $listing['farmer_account_status'] !== 'active'
    ) {
        throw new OrderException(
            'Farmer or farm is not eligible for sales',
            409
        );
    }

    if (!in_array(
        $listing['cultivation_status'],
        ['planned', 'cultivating'],
        true
    )) {
        throw new OrderException(
            'Crop is no longer accepting purchases',
            409
        );
    }

    $timezone = new DateTimeZone('Asia/Kolkata');

    $now = new DateTimeImmutable('now', $timezone);

    $deadline = new DateTimeImmutable(
        $listing['purchase_deadline'],
        $timezone
    );

    if ($deadline <= $now) {
        throw new OrderException(
            'Purchase deadline has expired',
            409
        );
    }

    if ($listing['currency'] !== 'INR') {
        throw new OrderException(
            'Unsupported listing currency'
        );
    }
}



function releaseExpiredOrderReservations(
    mysqli $conn,
    int $listingId
): int {

    $query = "SELECT o.id, o.shares
              FROM orders o
              
              WHERE o.listing_id = ? 
              AND o.order_status = 'pending_payment'
              AND o.payment_status = 'pending'
              AND o.reservation_status = 'reserved'
              AND o.reservation_expires_at <= UTC_TIMESTAMP()

              AND NOT EXISTS(
                SELECT 1 FROM payments p WHERE p.order_id = o.id
                )
              FOR UPDATE
              ";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "i", $listingId);

    mysqli_stmt_execute($stmt);

    $result = mysqli_stmt_get_result($stmt);

    $expiredOrders = $result->fetch_all(MYSQLI_ASSOC);

    mysqli_stmt_close($stmt);

    $releasedShares = 0;

    foreach($expiredOrders as $order){

        $orderId = (int) $order['id'];
        $query = "UPDATE orders SET order_status = 'expired', reservation_status = 'released', cancelled_at = UTC_TIMESTAMP() 
                    WHERE id = ? AND reservation_status = 'reserved'";
        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param($stmt, "i", $orderId);

        mysqli_stmt_execute($stmt);

        if($stmt->affected_rows === 1){
            $releasedShares += (int) $order['shares'];
        }

        mysqli_stmt_close($stmt);
    }

    if($releasedShares > 0){
        $query = "UPDATE crop_listings SET reserved_shares = reserved_shares - ? WHERE id = ? AND reserved_shares >= ?";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param($stmt, "iii", $releasedShares, $listingId, $releasedShares);

        mysqli_stmt_execute($stmt);

        if($stmt->affected_rows !== 1){
            mysqli_stmt_close($stmt);
            throw new OrderException(
                'Reservation inventory mismatch',
                500
            );
        }
        mysqli_stmt_close($stmt);
    }

    return $releasedShares;

}



function getCustomerOrder(
    mysqli $conn,
    int $customerId,
    int $orderId
): array {

    $stmt = $conn->prepare("
        SELECT
            o.*,

            cl.listing_title,

            c.id AS crop_id,
            c.crop_name,
            c.crop_variety,
            c.cultivation_status,

            f.farm_name,
            f.village,
            f.district,
            f.state,

            oa.agreement_version,
            oa.accepted_at AS agreement_accepted_at,

            CASE
                WHEN o.order_status = 'pending_payment'
                 AND o.reservation_status = 'reserved'
                 AND o.reservation_expires_at > UTC_TIMESTAMP()
                THEN 1
                ELSE 0
            END AS can_continue_payment

        FROM orders o

        INNER JOIN crop_listings cl
            ON cl.id = o.listing_id

        INNER JOIN crops c
            ON c.id = cl.crop_id

        INNER JOIN farms f
            ON f.id = c.farm_id

        INNER JOIN order_agreements oa
            ON oa.order_id = o.id

        WHERE o.id = ?
          AND o.customer_id = ?

        LIMIT 1
    ");

    $stmt->bind_param(
        "ii",
        $orderId,
        $customerId
    );

    $stmt->execute();

    $order = $stmt->get_result()->fetch_assoc();

    $stmt->close();

    if (!$order) {
        throw new OrderException(
            'Order not found',
            404
        );
    }

    $order['id'] = (int) $order['id'];

    $order['listing_id'] =
        (int) $order['listing_id'];

    $order['customer_id'] =
        (int) $order['customer_id'];

    $order['crop_id'] =
        (int) $order['crop_id'];

    $order['shares'] =
        (int) $order['shares'];

    $order['total_shares_snapshot'] =
        (int) $order['total_shares_snapshot'];

    $order['price_per_share_paise'] =
        (int) $order['price_per_share_paise'];

    $order['total_amount_paise'] =
        (int) $order['total_amount_paise'];

    $order['expected_yield_kg'] =
        (float) $order['expected_yield_kg'];

    $order['expected_quantity_kg'] =
        (float) $order['expected_quantity_kg'];

    $order['actual_quantity_kg'] =
        $order['actual_quantity_kg'] !== null
            ? (float) $order['actual_quantity_kg']
            : null;

    $order['can_continue_payment'] =
        (bool) $order['can_continue_payment'];

    $order['ownership_percentage'] = round(
        (
            $order['shares']
            / $order['total_shares_snapshot']
        ) * 100,
        2
    );

    $order['total_amount'] =
        $order['total_amount_paise'] / 100;

    $order['reservation_expires_at_utc'] =
        str_replace(
            ' ',
            'T',
            $order['reservation_expires_at']
        ) . 'Z';

    unset($order['idempotency_key']);

    return $order;
}


// ======================================================
// 9. CREATE CUSTOMER ORDER
// ======================================================

function createCustomerOrder(
    mysqli $conn,
    int $customerId,
    array $data
): array {

    $request = validateOrderRequest($data);

    $listingId = $request['listing_id'];
    $shares = $request['shares'];
    $idempotencyKey = $request['idempotency_key'];

    $conn->begin_transaction();

    try {

        // Serialize order creation for the same customer.
        lockOrderCustomer($conn, $customerId);

        // Check if this request was already processed.
        $existingOrder = findExistingOrderRequest(
            $conn,
            $customerId,
            $idempotencyKey
        );

        error_log(
            'Received agreement version: ' .
            var_export($request['agreement_version'], true)
        );

        error_log(
            'Expected agreement version: ' .
            var_export(PURCHASE_AGREEMENT_VERSION, true)
        );

        if ($existingOrder) {

            if (
                (int) $existingOrder['listing_id']
                    !== $listingId

                || (int) $existingOrder['shares']
                    !== $shares

                || (int) $existingOrder['price_per_share_paise']
                    !== $request['expected_price_per_share_paise']

                || $existingOrder['agreement_version']
                    !== $request['agreement_version']
            ) {
                throw new OrderException(
                    'Request key has already been used '
                    . 'with different purchase details',
                    409
                );
            }

            lockOrderListing($conn, $listingId);

            releaseExpiredOrderReservations(
                $conn,
                $listingId
            );

            $order = getCustomerOrder(
                $conn,
                $customerId,
                (int) $existingOrder['id']
            );

            $conn->commit();

            return [
                'created' => false,
                'order' => $order
            ];
        }

        if (
            $request['agreement_version']
            !== PURCHASE_AGREEMENT_VERSION
        ) {
            throw new OrderException(
                'Purchase agreement has changed. '
                . 'Please review the latest agreement.',
                409
            );
        }

        // Lock listing before changing inventory.
        $listing = lockOrderListing(
            $conn,
            $listingId
        );

        validateOrderListing($listing);

        // Release old reservations with no payment attempts.
        $releasedShares = releaseExpiredOrderReservations(
            $conn,
            $listingId
        );

        $availableShares =
            (int) $listing['available_shares']
            + $releasedShares;

        if ($shares > $availableShares) {
            throw new OrderException(
                'Only ' . $availableShares
                . ' shares are currently available',
                409
            );
        }

        // Calculate price using database value.
        $pricePerSharePaise = decimalPriceToPaise(
            (string) $listing['price_per_share']
        );

        if (
            $pricePerSharePaise
            !== $request['expected_price_per_share_paise']
        ) {
            throw new OrderException(
                'Share price has changed. '
                . 'Please review the purchase summary.',
                409
            );
        }

        $totalAmountPaise =
            $pricePerSharePaise * $shares;

        $platformFeeBps = 500;
        $platformFeePaise = intdiv($totalAmountPaise, 20)
            + (($totalAmountPaise % 20 >= 10) ? 1 : 0);

        $totalShares =
            (int) $listing['total_shares'];

        $expectedYield =
            (float) $listing['expected_yield_kg'];

        if ($totalShares <= 0 || $expectedYield <= 0) {
            throw new OrderException(
                'Invalid crop listing configuration',
                500
            );
        }

        $expectedQuantity = round(
            ($expectedYield / $totalShares) * $shares,
            3
        );

        $expectedHarvestDate =
            $listing['expected_harvest_date'];

        $orderNumber = generateOrderNumber();

        $currency = $listing['currency'];

        // Expiry cannot extend beyond purchase deadline.
        $utc = new DateTimeZone('UTC');

        $now = new DateTimeImmutable('now', $utc);

        $expiresAt = $now->modify(
            '+' . ORDER_RESERVATION_MINUTES . ' minutes'
        );

        $deadline = new DateTimeImmutable(
            $listing['purchase_deadline'],
            new DateTimeZone('Asia/Kolkata')
        );

        $deadline = $deadline->setTimezone($utc);

        if ($deadline < $expiresAt) {
            $expiresAt = $deadline;
        }

        if ($expiresAt <= $now) {
            throw new OrderException(
                'Purchase deadline has expired',
                409
            );
        }

        $expiry = $expiresAt->format('Y-m-d H:i:s');

        // Create order.
        $stmt = $conn->prepare("
            INSERT INTO orders (
                order_number,
                idempotency_key,
                customer_id,
                listing_id,
                shares,
                total_shares_snapshot,
                price_per_share_paise,
                total_amount_paise,
                platform_fee_bps,
                platform_fee_paise,
                currency,
                expected_yield_kg,
                expected_quantity_kg,
                expected_harvest_date,
                reservation_expires_at,
                created_at,
                updated_at
            )

            VALUES (
                ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?,
                UTC_TIMESTAMP(),
                UTC_TIMESTAMP()
            )
        ");

        $stmt->bind_param(
            "ssiiiiiiiisddss",
            $orderNumber,
            $idempotencyKey,
            $customerId,
            $listingId,
            $shares,
            $totalShares,
            $pricePerSharePaise,
            $totalAmountPaise,
            $platformFeeBps,
            $platformFeePaise,
            $currency,
            $expectedYield,
            $expectedQuantity,
            $expectedHarvestDate,
            $expiry
        );

        $stmt->execute();

        $orderId = (int) $conn->insert_id;

        $stmt->close();

        // Reserve the requested shares.
        $stmt = $conn->prepare("
            UPDATE crop_listings

            SET reserved_shares =
                reserved_shares + ?

            WHERE id = ?
              AND available_shares >= ?
        ");

        $stmt->bind_param(
            "iii",
            $shares,
            $listingId,
            $shares
        );

        $stmt->execute();

        if ($stmt->affected_rows !== 1) {

            $stmt->close();

            throw new OrderException(
                'Unable to reserve requested shares',
                409
            );
        }

        $stmt->close();

        // Store exact server-controlled agreement.
        $agreementVersion = PURCHASE_AGREEMENT_VERSION;

        $agreementText = getPurchaseAgreementText();

        $stmt = $conn->prepare("
            INSERT INTO order_agreements (
                order_id,
                customer_id,
                agreement_version,
                agreement_text,
                accepted_at
            )

            VALUES (?, ?, ?, ?, UTC_TIMESTAMP())
        ");

        $stmt->bind_param(
            "iiss",
            $orderId,
            $customerId,
            $agreementVersion,
            $agreementText
        );

        $stmt->execute();
        $stmt->close();

        $order = getCustomerOrder(
            $conn,
            $customerId,
            $orderId
        );

        // Everything succeeded.
        $conn->commit();

        return [
            'created' => true,
            'order' => $order
        ];

    } catch (Throwable $e) {

        $conn->rollback();

        throw $e;
    }
}


// ======================================================
// 10. CANCEL UNPAID CUSTOMER ORDER
// ======================================================

function cancelCustomerOrder(
    mysqli $conn,
    int $customerId,
    int $orderId
): array {

    $conn->begin_transaction();

    try {

        lockOrderCustomer($conn, $customerId);

        // Identify the listing before locking the order.
        $stmt = $conn->prepare("
            SELECT listing_id

            FROM orders

            WHERE id = ?
              AND customer_id = ?
        ");

        $stmt->bind_param(
            "ii",
            $orderId,
            $customerId
        );

        $stmt->execute();

        $reference = $stmt->get_result()->fetch_assoc();

        $stmt->close();

        if (!$reference) {
            throw new OrderException(
                'Order not found',
                404
            );
        }

        $listingId = (int) $reference['listing_id'];

        // Maintain listing-before-order locking sequence.
        lockOrderListing($conn, $listingId);

        releaseExpiredOrderReservations(
            $conn,
            $listingId
        );

        $stmt = $conn->prepare("
            SELECT *

            FROM orders

            WHERE id = ?
              AND customer_id = ?

            FOR UPDATE
        ");

        $stmt->bind_param(
            "ii",
            $orderId,
            $customerId
        );

        $stmt->execute();

        $order = $stmt->get_result()->fetch_assoc();

        $stmt->close();

        if (!$order) {
            throw new OrderException(
                'Order not found',
                404
            );
        }

        // Repeated cancellation is safe.
        if (
            in_array(
                $order['order_status'],
                ['cancelled', 'expired'],
                true
            )
            && $order['reservation_status'] === 'released'
        ) {

            $result = getCustomerOrder(
                $conn,
                $customerId,
                $orderId
            );

            $conn->commit();

            return $result;
        }

        if (
            $order['order_status'] !== 'pending_payment'
            || $order['payment_status'] !== 'pending'
            || $order['reservation_status'] !== 'reserved'
        ) {
            throw new OrderException(
                'This order cannot be cancelled directly',
                409
            );
        }

        // Never release inventory when a payment
        // attempt exists without gateway reconciliation.
        $stmt = $conn->prepare("
            SELECT id

            FROM payments

            WHERE order_id = ?

            LIMIT 1

            FOR UPDATE
        ");

        $stmt->bind_param("i", $orderId);
        $stmt->execute();

        $payment = $stmt->get_result()->fetch_assoc();

        $stmt->close();

        if ($payment) {
            throw new OrderException(
                'Payment verification is required '
                . 'before cancelling this order',
                409
            );
        }

        $shares = (int) $order['shares'];

        // Release reserved shares.
        $stmt = $conn->prepare("
            UPDATE crop_listings

            SET reserved_shares =
                reserved_shares - ?

            WHERE id = ?
              AND reserved_shares >= ?
        ");

        $stmt->bind_param(
            "iii",
            $shares,
            $listingId,
            $shares
        );

        $stmt->execute();

        if ($stmt->affected_rows !== 1) {

            $stmt->close();

            throw new OrderException(
                'Reservation inventory mismatch',
                500
            );
        }

        $stmt->close();

        // Update order status.
        $stmt = $conn->prepare("
            UPDATE orders

            SET
                order_status = 'cancelled',
                reservation_status = 'released',
                cancelled_at = UTC_TIMESTAMP(),
                updated_at = UTC_TIMESTAMP()

            WHERE id = ?
        ");

        $stmt->bind_param("i", $orderId);
        $stmt->execute();
        $stmt->close();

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


function getCustomerOrders(
    mysqli $conn,
    int $customerId,
    string $filter = 'all',
    int $page = 1,
    int $limit = 10
): array {

    $allowedFilters = [
        'all',
        'active',
        'pending',
        'completed',
        'cancelled'
    ];

    if(!in_array(
        $filter,
        $allowedFilters,
        true
    )){

        throw new OrderException(
            'Invalid order filter',
            400
        );
    }

    $page = max(1, $page);

    $limit = min(50, max(1, $limit));

    $offset = ($page - 1 )* $limit;

    $where = " WHERE o.customer_id = ?";

    switch($filter){

        case 'active':
            $where .= " AND o.order_status = 'confirmed' AND o.payment_status = 'paid'";
            break;

        case 'pending':

            $where .= " AND o.order_status = 'pending_payment'";

            break;

        case 'completed':

            $where .= " AND o.order_status = 'completed'";

            break;
        
        case 'cancelled':

            $where .= " AND o.order_status IN(
                            'cancelled',
                            'expired',
                            'crop_failed'
                        )";
            break;
    }

    $countQuery = "SELECT COUNT(*) AS total FROM orders o $where";

    $stmt = mysqli_prepare($conn, $countQuery);

    mysqli_stmt_bind_param($stmt, "i", $customerId);

    mysqli_stmt_execute($stmt);

    $countResult = mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    );

    $total = (int) $countResult['total'];

    // retrive customer orders 

    $query = "SELECT 
                o.id,
            o.order_number,
            o.customer_id,
            o.listing_id,

            o.shares,
            o.total_shares_snapshot,

            o.price_per_share_paise,
            o.total_amount_paise,
            o.platform_fee_bps,
            o.platform_fee_paise,
            o.payable_amount_paise,
            o.currency,

            o.expected_yield_kg,
            o.expected_quantity_kg,
            o.actual_quantity_kg,

            o.expected_harvest_date,

            o.order_status,
            o.payment_status,
            o.reservation_status,

            o.reservation_expires_at,

            o.created_at,
            o.confirmed_at,
            o.completed_at,

            cl.listing_title,

            c.id AS crop_id,
            c.crop_name,
            c.crop_variety,
            c.cultivation_status,

            f.farm_name,
            f.village,
            f.district,
            f.state,

            oa.agreement_version,

            (
                SELECT cu.progress_percentage

                FROM cultivation_updates cu

                WHERE cu.crop_id = c.id
                AND cu.is_visible = 1
                AND cu.progress_percentage IS NOT NULL

                ORDER BY cu.created_at DESC,
                         cu.id DESC

                LIMIT 1

            ) AS cultivation_progress,

            CASE

                WHEN o.order_status = 'pending_payment'

                AND o.payment_status = 'pending'

                AND o.reservation_status = 'reserved'

                AND o.reservation_expires_at
                    > UTC_TIMESTAMP()

                THEN 1

                ELSE 0

            END AS can_continue_payment

        FROM orders o

        INNER JOIN crop_listings cl
            ON o.listing_id = cl.id

        INNER JOIN crops c
            ON cl.crop_id = c.id

        INNER JOIN farms f
            ON c.farm_id = f.id

        INNER JOIN order_agreements oa
            ON oa.order_id = o.id

        $where

        ORDER BY o.created_at DESC, o.id DESC

        LIMIT ? OFFSET ?";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "iii", $customerId, $limit, $offset);

    mysqli_stmt_execute($stmt);

    $result = mysqli_stmt_get_result(
        $stmt
    );

    $orders = [];

     while ($row = mysqli_fetch_assoc($result)) {

        // Convert integer fields.

        $integerFields = [
            'id',
            'customer_id',
            'listing_id',
            'crop_id',
            'shares',
            'total_shares_snapshot',
            'price_per_share_paise',
            'total_amount_paise',
            'platform_fee_bps',
            'platform_fee_paise',
            'payable_amount_paise'
        ];

        foreach ($integerFields as $field) {

            $row[$field] = (int) $row[$field];
        }

        // Convert decimal fields.

        $row['expected_yield_kg'] =
            (float) $row['expected_yield_kg'];

        $row['expected_quantity_kg'] =
            (float) $row['expected_quantity_kg'];

        $row['actual_quantity_kg'] =
            $row['actual_quantity_kg'] !== null
                ? (float) $row['actual_quantity_kg']
                : null;

        $row['cultivation_progress'] =
            $row['cultivation_progress'] !== null
                ? (int) $row['cultivation_progress']
                : null;

        $row['can_continue_payment'] =
            (bool) $row['can_continue_payment'];

        // Calculate ownership percentage.

        $row['ownership_percentage'] = round(

            (
                $row['shares']
                / $row['total_shares_snapshot']
            ) * 100,

            2
        );

        // Convert paise into rupees.

        $row['total_amount'] =
            $row['total_amount_paise'] / 100;

        // Return UTC-compatible timestamp.

        $row['reservation_expires_at_utc'] =
            str_replace(
                ' ',
                'T',
                $row['reservation_expires_at']
            ) . 'Z';

        $orders[] = $row;
    }

    return [

        'orders' => $orders,

        'pagination' => [

            'current_page' => $page,

            'limit' => $limit,

            'total_records' => $total,

            'total_pages' => (int) ceil(
                $total / $limit
            ),

            'has_more' =>
                ($offset + count($orders)) < $total
        ]
    ];
}