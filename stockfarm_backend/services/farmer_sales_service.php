<?php

require_once __DIR__ . '/order_service.php';


// ==================================================
// FARMER EARNINGS SUMMARY
// ==================================================

function getFarmerEarnings(
    mysqli $conn,
    int $userId
): array {

    $query = "
        SELECT

            COUNT(o.id) AS confirmed_orders,

            COUNT(DISTINCT o.customer_id)
                AS total_customers,

            COUNT(DISTINCT c.id)
                AS crops_with_sales,

            COALESCE(SUM(o.shares), 0)
                AS total_shares_sold,

            COALESCE(SUM(o.total_amount_paise), 0)
                AS gross_sales_paise,

            COALESCE(SUM(
                CASE
                    WHEN o.order_status = 'completed'
                    THEN o.total_amount_paise
                    ELSE 0
                END
            ), 0) AS completed_order_value_paise

        FROM orders o

        INNER JOIN crop_listings cl
            ON o.listing_id = cl.id

        INNER JOIN crops c
            ON cl.crop_id = c.id

        INNER JOIN farms f
            ON c.farm_id = f.id

        INNER JOIN farmer_profiles fp
            ON f.farmer_id = fp.id

        WHERE fp.user_id = ?

        AND o.payment_status = 'paid'

        AND o.reservation_status = 'converted'

        AND o.order_status IN (
            'confirmed',
            'completed'
        )
    ";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param(
        $stmt,
        "i",
        $userId
    );

    mysqli_stmt_execute($stmt);

    $row = mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    );

    $grossSales =
        (int) $row['gross_sales_paise'];

    mysqli_stmt_close($stmt);

    $completed = (int) $row['completed_order_value_paise'];
    $pending = $grossSales - $completed;

    // Aggregate reports once per crop report, not once per order.
    $stmt = $conn->prepare("
        SELECT COALESCE(SUM(r.farmer_compensation_paise), 0) AS compensation
        FROM disaster_reports r
        JOIN crops c ON c.id = r.crop_id
        JOIN farms f ON f.id = c.farm_id
        JOIN farmer_profiles fp ON fp.id = f.farmer_id
        WHERE fp.user_id = ?
          AND r.verification_status = 'approved'
          AND c.cultivation_status = 'failed'
    ");
    $stmt->bind_param('i', $userId);
    $stmt->execute();
    $compensation = (int) $stmt->get_result()->fetch_assoc()['compensation'];
    $stmt->close();

    return [
        'pending_earnings_paise' => $pending,
        'disaster_compensation_paise' => $compensation,
        'eligible_earnings_paise' => $completed + $compensation,

        'confirmed_orders' =>
            (int) $row['confirmed_orders'],

        'total_customers' =>
            (int) $row['total_customers'],

        'crops_with_sales' =>
            (int) $row['crops_with_sales'],

        'total_shares_sold' =>
            (int) $row['total_shares_sold'],

        'gross_sales_paise' =>
            $grossSales,

        'gross_sales' =>
            $grossSales / 100,

        'completed_order_value_paise' =>
            (int) $row['completed_order_value_paise'],

        'unsettled_gross_paise' =>
            $grossSales,

        'settled_amount_paise' => 0,

        'settlement_enabled' => false,

        'currency' => 'INR',

        'payment_mode' => 'test'
    ];
}


// ==================================================
// CROP-WISE SALES
// ==================================================

function getFarmerCropSales(
    mysqli $conn,
    int $userId,
    int $page = 1,
    int $limit = 10
): array {

    $page = min(1000000, max(1, $page));

    $limit = min(50, max(1, $limit));

    $offset = ($page - 1) * $limit;


    // Count farmer's crop listings.

    $query = "
        SELECT COUNT(cl.id) AS total

        FROM crop_listings cl

        INNER JOIN crops c
            ON cl.crop_id = c.id

        INNER JOIN farms f
            ON c.farm_id = f.id

        INNER JOIN farmer_profiles fp
            ON f.farmer_id = fp.id

        WHERE fp.user_id = ?
    ";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param(
        $stmt,
        "i",
        $userId
    );

    mysqli_stmt_execute($stmt);

    $count = mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    );

    $total = (int) $count['total'];


    // Retrieve listing-wise sales.

    $query = "
        SELECT

            cl.id AS listing_id,

            c.id AS crop_id,

            cl.listing_title,

            c.crop_name,

            c.crop_variety,

            f.farm_name,

            c.cultivation_status,

            c.expected_harvest_date,

            cl.listing_status,

            cl.verification_status,

            cl.total_shares,

            cl.sold_shares,

            cl.reserved_shares,

            cl.available_shares,

            cl.price_per_share,

            cl.total_listing_value,

            cl.currency,

            COALESCE(s.confirmed_orders, 0)
                AS confirmed_orders,

            COALESCE(s.total_customers, 0)
                AS total_customers,

            COALESCE(s.gross_sales_paise, 0)
                AS gross_sales_paise

        FROM crop_listings cl

        INNER JOIN crops c
            ON cl.crop_id = c.id

        INNER JOIN farms f
            ON c.farm_id = f.id

        INNER JOIN farmer_profiles fp
            ON f.farmer_id = fp.id

        LEFT JOIN (

            SELECT

                listing_id,

                COUNT(id) AS confirmed_orders,

                COUNT(DISTINCT customer_id)
                    AS total_customers,

                SUM(total_amount_paise)
                    AS gross_sales_paise

            FROM orders

            WHERE payment_status = 'paid'

            AND reservation_status = 'converted'

            AND order_status IN (
                'confirmed',
                'completed'
            )

            GROUP BY listing_id

        ) s ON s.listing_id = cl.id

        WHERE fp.user_id = ?

        ORDER BY cl.created_at DESC, cl.id DESC

        LIMIT ? OFFSET ?
    ";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param(
        $stmt,
        "iii",
        $userId,
        $limit,
        $offset
    );

    mysqli_stmt_execute($stmt);

    $result = mysqli_stmt_get_result($stmt);

    $listings = [];

    while ($row = mysqli_fetch_assoc($result)) {

        $integerFields = [

            'listing_id',

            'crop_id',

            'total_shares',

            'sold_shares',

            'reserved_shares',

            'available_shares',

            'confirmed_orders',

            'total_customers',

            'gross_sales_paise'
        ];

        foreach ($integerFields as $field) {

            $row[$field] = (int) $row[$field];
        }

        $row['price_per_share'] =
            (float) $row['price_per_share'];

        $row['total_listing_value'] =
            (float) $row['total_listing_value'];

        $row['gross_sales'] =
            $row['gross_sales_paise'] / 100;

        $row['sold_percentage'] =
            $row['total_shares'] > 0

                ? round(
                    (
                        $row['sold_shares']
                        / $row['total_shares']
                    ) * 100,
                    2
                )

                : 0;

        $listings[] = $row;
    }

    return [

        'listings' => $listings,

        'pagination' => [

            'current_page' => $page,

            'limit' => $limit,

            'total_records' => $total,

            'total_pages' =>
                (int) ceil($total / $limit),

            'has_more' =>
                ($offset + count($listings)) < $total
        ]
    ];
}


// ==================================================
// VALIDATE FARMER LISTING OWNERSHIP
// ==================================================

function getFarmerSalesListing(
    mysqli $conn,
    int $userId,
    int $listingId
): array {

    $query = "
        SELECT

            cl.id AS listing_id,

            cl.listing_title,

            cl.total_shares,

            cl.sold_shares,

            cl.reserved_shares,

            cl.available_shares,

            cl.listing_status,

            c.id AS crop_id,

            c.crop_name,

            c.crop_variety,

            c.cultivation_status,

            f.farm_name

        FROM crop_listings cl

        INNER JOIN crops c
            ON cl.crop_id = c.id

        INNER JOIN farms f
            ON c.farm_id = f.id

        INNER JOIN farmer_profiles fp
            ON f.farmer_id = fp.id

        WHERE cl.id = ?

        AND fp.user_id = ?

        LIMIT 1
    ";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param(
        $stmt,
        "ii",
        $listingId,
        $userId
    );

    mysqli_stmt_execute($stmt);

    $listing = mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    );

    if (!$listing) {

        throw new OrderException(
            'Crop listing not found',
            404
        );
    }

    foreach ([
        'listing_id',
        'crop_id',
        'total_shares',
        'sold_shares',
        'reserved_shares',
        'available_shares'
    ] as $field) {

        $listing[$field] = (int) $listing[$field];
    }

    return $listing;
}


function getFarmerSaleOrders(
    mysqli $conn,
    int $userId,
    int $listingId,
    int $page = 1,
    int $limit = 10
): array {

    $listing = getFarmerSalesListing(
        $conn,
        $userId,
        $listingId
    );

    $page = min(1000000, max(1, $page));

    $limit = min(50, max(1, $limit));

    $offset = ($page - 1) * $limit;


    // Only converted purchases.

    $where = "
        WHERE o.listing_id = ?

        AND o.reservation_status = 'converted'

        AND o.order_status IN (
            'confirmed',
            'completed',
            'crop_failed'
        )
    ";


    // Count orders.

    $query = "
        SELECT COUNT(o.id) AS total

        FROM orders o

        $where
    ";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param(
        $stmt,
        "i",
        $listingId
    );

    mysqli_stmt_execute($stmt);

    $count = mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    );

    $total = (int) $count['total'];


    // Retrieve purchase records.

    $query = "
        SELECT

            o.id AS order_id,

            o.order_number,

            u.full_name AS customer_name,

            o.shares,

            o.total_shares_snapshot,

            o.price_per_share_paise,

            o.total_amount_paise,

            o.currency,

            o.expected_quantity_kg,

            o.actual_quantity_kg,

            o.order_status,

            o.payment_status,

            o.confirmed_at,

            o.created_at

        FROM orders o

        INNER JOIN users u
            ON o.customer_id = u.id

        $where

        ORDER BY o.created_at DESC, o.id DESC

        LIMIT ? OFFSET ?
    ";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param(
        $stmt,
        "iii",
        $listingId,
        $limit,
        $offset
    );

    mysqli_stmt_execute($stmt);

    $result = mysqli_stmt_get_result($stmt);

    $orders = [];

    while ($row = mysqli_fetch_assoc($result)) {

        foreach ([

            'order_id',

            'shares',

            'total_shares_snapshot',

            'price_per_share_paise',

            'total_amount_paise'

        ] as $field) {

            $row[$field] = (int) $row[$field];
        }

        $row['expected_quantity_kg'] =
            (float) $row['expected_quantity_kg'];

        $row['actual_quantity_kg'] =
            $row['actual_quantity_kg'] !== null

                ? (float) $row['actual_quantity_kg']

                : null;

        $row['total_amount'] =
            $row['total_amount_paise'] / 100;

        $row['ownership_percentage'] =

            $row['total_shares_snapshot'] > 0

                ? round(
                    (
                        $row['shares']
                        / $row['total_shares_snapshot']
                    ) * 100,
                    2
                )

                : 0;

        $orders[] = $row;
    }

    return [

        'listing' => $listing,

        'orders' => $orders,

        'pagination' => [

            'current_page' => $page,

            'limit' => $limit,

            'total_records' => $total,

            'total_pages' =>
                (int) ceil($total / $limit),

            'has_more' =>
                ($offset + count($orders)) < $total
        ]
    ];
}
