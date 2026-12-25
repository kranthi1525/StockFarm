<?php

require_once __DIR__ . '/order_service.php';

function getCustomerTrackingOrder(
    mysqli $conn,
    int $customerId,
    int $orderId
): array {

    $order = getCustomerOrder(
        $conn,
        $customerId,
        $orderId
    );

    $allowedStatuses = [
        'confirmed',
        'completed',
        'crop_failed'
    ];

    if(
        !in_array(
            $order['order_status'],
            $allowedStatuses,
            true
        ) || $order['reservation_status'] != 'converted'
    ) {

        throw new OrderException(
            'Cultivation tracking is available for purchased shares',
            403
        );
    }

    return $order;
}


function getCustomerOrderUpdates(
    mysqli $conn,
    int $customerId,
    int $orderId,
    int $page = 1,
    int $limit = 10
): array {

    $order = getCustomerTrackingOrder(
        $conn,
        $customerId,
        $orderId
    );

    $cropId = (int) $order['crop_id'];

    $pave = min(1000000, max(1, $page));

    $offset = ($page - 1) * $limit;

    $query = "SELECT COUNT(*) AS total FROM cultivation_updates WHERE crop_id = ? AND is_visible = 1";
    
    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "i", $cropId);

    mysqli_stmt_execute($stmt);

    $count = mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    );

    $total = (int) $count['total'];

    $query = "SELECT progress_percentage FROM cultivation_updates 
                WHERE crop_id = ? AND is_visible = 1 
                AND progress_percentage IS NOT NULL
                ORDER BY created_at DESC, id DESC LIMIT 1";
    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "i", $cropId);

    mysqli_stmt_execute($stmt);

    $progressResult = mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    );

    $latestProgress = $progressResult ? (int) $progressResult['progress_percentage'] : null;

    $query = "SELECT
            id,
            crop_id,
            growth_stage,
            update_type,
            title,
            description,
            progress_percentage,
            update_date,
            created_at,

            CASE
                WHEN image_path IS NOT NULL
                AND image_path != ''
                THEN 1
                ELSE 0
            END AS has_image

        FROM cultivation_updates

        WHERE crop_id = ?
        AND is_visible = 1

        ORDER BY created_at DESC, id DESC

        LIMIT ? OFFSET ?";
    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "iii", $cropId, $limit, $offset);

    mysqli_stmt_execute($stmt);

    $result = mysqli_stmt_get_result($stmt);

    $updates = [];

    while ($row = mysqli_fetch_assoc($result)) {

        $row['id'] = (int) $row['id'];

        $row['crop_id'] = (int) $row['crop_id'];

        $row['progress_percentage'] =
            $row['progress_percentage'] !== null
                ? (int) $row['progress_percentage']
                : null;

        $row['has_image'] =
            (bool) $row['has_image'];

        $updates[] = $row;
    }


    // Build tracking response.

    return [

        'order' => $order,

        'tracking' => [

            'crop_id' => $cropId,

            'cultivation_status' =>
                $order['cultivation_status'],

            'latest_progress' =>
                $latestProgress,

            'total_updates' =>
                $total,

            'expected_harvest_date' =>
                $order['expected_harvest_date'],

            'expected_quantity_kg' =>
                $order['expected_quantity_kg'],

            'actual_quantity_kg' =>
                $order['actual_quantity_kg']
        ],

        'updates' => $updates,

        'pagination' => [

            'current_page' => $page,

            'limit' => $limit,

            'total_records' => $total,

            'total_pages' => (int) ceil(
                $total / $limit
            ),

            'has_more' =>
                ($offset + count($updates)) < $total
        ]
    ];
}


function getCustomerOrderUpdateImage(
    mysqli $conn,
    int $customerId,
    int $orderId,
    int $updateId
): array {

    // Verify that this customer owns the order.

    $order = getCustomerTrackingOrder(
        $conn,
        $customerId,
        $orderId
    );

    $cropId = (int) $order['crop_id'];


    // The update must belong to the purchased crop.

    $query = "
        SELECT
            id,
            image_path,
            image_mime_type,
            image_size

        FROM cultivation_updates

        WHERE id = ?
        AND crop_id = ?
        AND is_visible = 1
        AND image_path IS NOT NULL

        LIMIT 1
    ";

    $stmt = mysqli_prepare(
        $conn,
        $query
    );

    mysqli_stmt_bind_param(
        $stmt,
        "ii",
        $updateId,
        $cropId
    );

    mysqli_stmt_execute($stmt);

    $image = mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    );

    if (!$image || empty($image['image_path'])) {

        throw new OrderException(
            'Cultivation image not found',
            404
        );
    }

    return $image;
}