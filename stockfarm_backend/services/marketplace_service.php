<?php

require_once __DIR__ . '/../helpers/response.php';
require_once __DIR__ . '/../helpers/crop_upload.php';


function marketplaceBaseJoin(): string {

    return "
        FROM crop_listings cl

        INNER JOIN crops c
            ON cl.crop_id = c.id

        INNER JOIN farms f
            ON c.farm_id = f.id

        INNER JOIN farmer_profiles fp
            ON f.farmer_id = fp.id

        INNER JOIN users u
            ON fp.user_id = u.id
    ";
}

function marketplaceText(
    array $input,
    string $key,
    int $maxLength = 100
): string {

    $value = $input[$key] ?? '';

    if (!is_string($value)) {

        sendResponse(
            false,
            "Invalid $key",
            null,
            422
        );
    }

    $value = trim($value);

    if (strlen($value) > $maxLength) {

        sendResponse(
            false,
            "$key is too long",
            null,
            422
        );
    }

    return $value;
}


function marketplaceInteger(
    array $input,
    string $key,
    int $default,
    int $min,
    int $max
): int {

    $value = filter_var(
        $input[$key] ?? $default,
        FILTER_VALIDATE_INT,
        [
            'options' => [
                'min_range' => $min,
                'max_range' => $max
            ]
        ]
    );

    if ($value === false) {

        sendResponse(
            false,
            "Invalid $key",
            null,
            422
        );
    }

    return $value;
}


function validateMarketplaceFilters(
    array $input
): array {

    $search = marketplaceText($input, 'search');

    $category = marketplaceText($input, 'category');

    $state = marketplaceText($input, 'state');

    $district = marketplaceText($input, 'district');

    $sort = marketplaceText($input, 'sort');

    if ($sort === '') {
        $sort = 'latest';
    }

    $categories = [
        'cereals',
        'pulses',
        'vegetables',
        'fruits',
        'oilseeds',
        'spices',
        'millets',
        'other'
    ];

    if (
        $category !== '' &&
        !in_array($category, $categories, true)
    ) {

        sendResponse(
            false,
            'Invalid crop category',
            null,
            422
        );
    }

    $allowedSorts = [
        'latest',
        'price_low',
        'price_high',
        'harvest_soon',
        'deadline_soon'
    ];

    if (!in_array($sort, $allowedSorts, true)) {

        sendResponse(
            false,
            'Invalid sorting option',
            null,
            422
        );
    }

    return [
        'search' => $search,
        'category' => $category,
        'state' => $state,
        'district' => $district,
        'sort' => $sort,

        'page' => marketplaceInteger(
            $input, 'page', 1, 1, 10000
        ),

        'per_page' => marketplaceInteger(
            $input, 'per_page', 10, 1, 50
        )
    ];
}



function marketplaceEligibility(): string {

    return "
        u.status = 'active'

        AND u.role = 'farmer'

        AND fp.verification_status = 'verified'

        AND f.verification_status = 'approved'

        AND f.is_active = 1

        AND c.is_active = 1

        AND c.cultivation_status IN (
            'planned',
            'cultivating'
        )

        AND cl.verification_status = 'approved'

        AND cl.listing_status = 'published'

        AND cl.available_shares > 0

        AND cl.purchase_deadline >
            DATE_ADD(
                UTC_TIMESTAMP(),
                INTERVAL 330 MINUTE
            )

        AND c.expected_harvest_date >
            DATE(
                DATE_ADD(
                    UTC_TIMESTAMP(),
                    INTERVAL 330 MINUTE
                )
            )
    ";
}


function marketplaceListingColumns(): string {

    return "
        cl.id AS listing_id,

        c.id AS crop_id,

        cl.listing_title,

        c.crop_name,
        c.crop_variety,
        c.crop_category,

        f.id AS farm_id,
        f.farm_name,

        u.full_name AS farmer_name,

        f.village,
        f.district,
        f.state,

        c.farming_method,

        c.cultivation_status,
        c.cultivation_start_date,
        c.expected_harvest_date,

        c.expected_yield_kg,

        cl.total_shares,
        cl.sold_shares,
        cl.reserved_shares,
        cl.available_shares,

        cl.price_per_share,
        cl.total_listing_value,
        cl.currency,

        cl.purchase_deadline,
        cl.published_at,

        (
            SELECT ci.id

            FROM crop_images ci

            WHERE ci.crop_id = c.id

            ORDER BY
                ci.display_order ASC,
                ci.id ASC

            LIMIT 1

        ) AS cover_image_id
    ";
}

function formatMarketplaceListing(
    array $listing
): array {

    $integerFields = [
        'listing_id',
        'crop_id',
        'farm_id',
        'total_shares',
        'sold_shares',
        'reserved_shares',
        'available_shares'
    ];

    foreach ($integerFields as $field) {

        $listing[$field] = (int) $listing[$field];
    }

    $decimalFields = [
        'expected_yield_kg',
        'price_per_share',
        'total_listing_value'
    ];

    foreach ($decimalFields as $field) {

        $listing[$field] = (float) $listing[$field];
    }

    $listing['cover_image_id'] =
        $listing['cover_image_id'] !== null
            ? (int) $listing['cover_image_id']
            : null;

    $totalShares = $listing['total_shares'];

    $expectedYield = $listing['expected_yield_kg'];

    $listing['expected_quantity_per_share'] =
        $totalShares > 0
            ? round($expectedYield / $totalShares, 3)
            : 0;

    $listing['estimated_price_per_kg'] =
        $expectedYield > 0
            ? round(
                $listing['total_listing_value'] /
                $expectedYield,
                2
            )
            : null;

    $listing['sold_percentage'] =
        $totalShares > 0
            ? round(
                $listing['sold_shares'] /
                $totalShares * 100,
                2
            )
            : 0;

    return $listing;
}

function getMarketplaceListings(
    mysqli $conn,
    array $input
): void {

    $filters = validateMarketplaceFilters($input);

    $conditions = [
        marketplaceEligibility()
    ];

    $params = [];

    $types = '';


    // Search filter

    if ($filters['search'] !== '') {

        $conditions[] = "
            (
                c.crop_name LIKE ?

                OR c.crop_variety LIKE ?

                OR cl.listing_title LIKE ?

                OR f.farm_name LIKE ?
            )
        ";

        $search = '%' . $filters['search'] . '%';

        for ($i = 0; $i < 4; $i++) {

            $params[] = $search;

            $types .= 's';
        }
    }


    // Category filter

    if ($filters['category'] !== '') {

        $conditions[] = "c.crop_category = ?";

        $params[] = $filters['category'];

        $types .= 's';
    }


    // State filter

    if ($filters['state'] !== '') {

        $conditions[] = "f.state = ?";

        $params[] = $filters['state'];

        $types .= 's';
    }


    // District filter

    if ($filters['district'] !== '') {

        $conditions[] = "f.district = ?";

        $params[] = $filters['district'];

        $types .= 's';
    }


    $where = implode(' AND ', $conditions);

    $baseJoin = marketplaceBaseJoin();


    // Sorting

    $sortOptions = [

        'latest' =>
            'cl.published_at DESC, cl.id DESC',

        'price_low' =>
            'cl.price_per_share ASC, cl.id DESC',

        'price_high' =>
            'cl.price_per_share DESC, cl.id DESC',

        'harvest_soon' =>
            'c.expected_harvest_date ASC, cl.id DESC',

        'deadline_soon' =>
            'cl.purchase_deadline ASC, cl.id DESC'
    ];

    $orderBy = $sortOptions[$filters['sort']];


    // Count matching listings

    $countSql = "
        SELECT COUNT(*) AS total

        $baseJoin

        WHERE $where
    ";

    $countStmt = $conn->prepare($countSql);

    if ($types !== '') {

        $countStmt->bind_param(
            $types,
            ...$params
        );
    }

    $countStmt->execute();

    $countResult = $countStmt
        ->get_result()
        ->fetch_assoc();

    $total = (int) $countResult['total'];

    $countStmt->close();


    // Pagination

    $page = $filters['page'];

    $perPage = $filters['per_page'];

    $offset = ($page - 1) * $perPage;


    // Fetch listings

    $columns = marketplaceListingColumns();

    $sql = "
        SELECT $columns

        $baseJoin

        WHERE $where

        ORDER BY $orderBy

        LIMIT ? OFFSET ?
    ";

    $params[] = $perPage;

    $params[] = $offset;

    $types .= 'ii';

    $stmt = $conn->prepare($sql);

    $stmt->bind_param(
        $types,
        ...$params
    );

    $stmt->execute();

    $result = $stmt->get_result();

    $listings = [];

    while ($row = $result->fetch_assoc()) {

        $listings[] = formatMarketplaceListing($row);
    }

    $stmt->close();


    $totalPages = (int) ceil(
        $total / $perPage
    );

    sendResponse(
        true,
        'Marketplace listings fetched successfully',
        [
            'total_listings' => $total,

            'page' => $page,

            'per_page' => $perPage,

            'total_pages' => $totalPages,

            'has_more' => $page < $totalPages,

            'listings' => $listings
        ],
        200
    );
}

function getMarketplaceListing(
    mysqli $conn,
    int $listingId
): void {

    $columns = marketplaceListingColumns();
    $baseJoin = marketplaceBaseJoin();
    $eligibility = marketplaceEligibility();

    $query = "SELECT $columns, 
                    c.description, 
                    c.cultivation_area, 
                    c.land_area_unit, 
                    c.irrigation_type, 
                    f.soil_type, 
                    f.pincode,
                    (
                        SELECT COUNT(*) FROM cultivation_updates cu
                        WHERE cu.crop_id = c.id AND cu.is_visible = 1
                    ) AS total_updates,
                    (
                        SELECT cu.progress_percentage FROM cultivation_updates cu
                        WHERE cu.crop_id = c.id AND cu.progress_percentage IS NOT NULL
                        ORDER BY
                            cu.created_at DESC,
                            cu.id DESC
                        LIMIT 1                    
                    ) AS latest_progress

                    $baseJoin

                    where cl.id = ?

                    AND $eligibility LIMIT 1
                    " ;

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "i", $listingId);

    mysqli_stmt_execute($stmt);

    $listing = mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    );

    if(!$listing){

        sendResponse(
            false,
            "Listing is unavailable",
            null,
            404
        );
    }

    $listing = formatMarketplaceListing($listing);

    $listing['cultivation_area'] = (float) $listing['cultivation_area'];

    $listing['total_updates'] = (int) $listing['total_updates'];

    $listing['latest_progress'] = $listing['latest_progress'] != null ? (int) $listing['latest_progress'] : null;

    $cropId = $listing['crop_id'];

    $imagequery = "SELECT id, crop_id, caption, display_order FROM crop_images WHERE crop_id = ? ORDER BY display_order ASC, id ASC";

    $stmt = mysqli_prepare($conn, $imagequery);

    mysqli_stmt_bind_param($stmt, "i", $cropId);

    mysqli_stmt_execute($stmt);

    $imageResults = mysqli_stmt_get_result($stmt);

    $images = [];

    while($image = $imageResults->fetch_assoc()){

        $image['id'] = (int)$image['id'];

         $image['crop_id'] = (int) $image['crop_id'];

        $image['display_order'] = (int) $image['display_order'];

        $images[] = $image;
    }

    mysqli_stmt_close($stmt);

    sendResponse(
        true,
        'Listing details fetched successfully',
        [
            'listing' => $listing,
            'images'=> $images,
            'purchase_information' => [
                'minimum_shares' => 1,
                'maximum_shares' =>$listing['available_shares'],
                'yield_is_estimated' => true,
                'yield_notice' =>
                    'Actual produce allocation depends '
                    . 'on the independently verified '
                    . 'final harvest.'
            ]
        ],
        200
    );
}


function getMarketplaceLocations(
    mysqli $conn
): void {

    $baseJoin = marketplaceBaseJoin();
    $eligibility = marketplaceEligibility();

    $query = "SELECT f.state, f.district, COUNT(*) AS total_listings $baseJoin WHERE $eligibility GROUP BY f.state, f.district ORDER BY f.state ASC, f.district ASC";

    $result = $conn->query($query);

    $states = [];

    while ($row = $result->fetch_assoc()){
        $state = $row['state'];
        $count = (int) $row['total_listings'];
        if(!isset($states[$state])){
            $states[$state] = [
                'state' => $state,
                'total_listings' => 0,
                'districts' =>[]
            ];
        }

         $states[$state]['districts'][] = [

            'district' => $row['district'],

            'total_listings' => $count
        ];

        $states[$state]['total_listings'] += $count;
    }

    sendResponse(
        true,
        'Marketplace locations fetched successfully',
        [
            'states' => array_values($states)
        ],
        200
    );

}

function viewMarketplaceImage(
    mysqli $conn,
    int $imageId
): void {

    $baseJoin = marketplaceBaseJoin();

    $eligibility = marketplaceEligibility();

    $sql = "
        SELECT

            ci.file_path,

            ci.mime_type,

            ci.file_size

        $baseJoin

        INNER JOIN crop_images ci

            ON ci.crop_id = c.id

        WHERE ci.id = ?

        AND $eligibility

        LIMIT 1
    ";

    $stmt = $conn->prepare($sql);

    $stmt->bind_param("i", $imageId);

    $stmt->execute();

    $image = $stmt
        ->get_result()
        ->fetch_assoc();

    $stmt->close();


    if (!$image) {

        sendResponse(
            false,
            'Image is unavailable',
            null,
            404
        );
    }


    $path = resolveCropImagePath(
        $image['file_path']
    );

    if (!$path || !is_file($path)) {

        sendResponse(
            false,
            'Image file not found',
            null,
            404
        );
    }


    $allowedMimeTypes = [
        'image/jpeg',
        'image/png'
    ];

    if (
        !in_array(
            $image['mime_type'],
            $allowedMimeTypes,
            true
        )
    ) {

        sendResponse(
            false,
            'Unsupported image type',
            null,
            415
        );
    }


    $file = fopen($path, 'rb');

    if ($file === false) {

        sendResponse(
            false,
            'Unable to open image',
            null,
            500
        );
    }


    // Remove unwanted output before binary response

    while (ob_get_level() > 0) {

        if (!ob_end_clean()) {
            break;
        }
    }


    header(
        'Content-Type: ' . $image['mime_type']
    );

    header(
        'Content-Length: ' . filesize($path)
    );

    header('Content-Disposition: inline');

    header('Cache-Control: private, no-store');

    header('X-Content-Type-Options: nosniff');


    fpassthru($file);

    fclose($file);

    exit;
}

