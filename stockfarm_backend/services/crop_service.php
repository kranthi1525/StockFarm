<?php


require_once __DIR__ . '/../helpers/response.php';
require_once __DIR__ . '/../helpers/validation.php';
require_once __DIR__ . '/../helpers/crop_upload.php';

function getCropFarmerId(
    mysqli $conn,
    int $userId
): int {

    $query = "SELECT id FROM farmer_profiles WHERE user_id = ? AND verification_status = 'verified'";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "i", $userId);

    mysqli_stmt_execute($stmt);

    $farmer = mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    );

    if(!$farmer){

        sendResponse(
            false,
            "Farmer verification required",
            null,
            403
        );
    }

    return (int)$farmer["id"];
}

function requireCropId(array $data): int {

    $cropId = filter_var(
        $data["crop_id"] ?? null,
        FILTER_VALIDATE_INT,
        ["options" => ["min_range" => 1]]
    );

    if($cropId === false){

        sendResponse(
            false,
            "Invalid crop ID",
            null,
            422
        );
    }

    return $cropId;
}

function getOwnedCrop(
    mysqli $conn,
    int $farmerId,
    int $cropId,
    bool $lock = false
): ?array {

    $sql = "SELECT
                c.*,
                f.farmer_id,
                f.farm_name,
                f.verification_status AS farm_status,
                f.is_active AS farm_is_active,
                f.village,
                f.district,
                f.state,
                f.pincode,

                cl.id AS listing_id,
                cl.verification_status AS listing_verification_status,
                cl.listing_status

            FROM crops c 
            JOIN farms f
                ON c.farm_id = f.id
            LEFT JOIN crop_listings cl 
                ON c.id = cl.crop_id

            WHERE c.id = ? AND f.farmer_id = ?
            ";

    if ($lock) {
        $sql .= " FOR UPDATE";
    }

    $stmt = mysqli_prepare($conn, $sql);

    mysqli_stmt_bind_param($stmt, "ii", $cropId, $farmerId);

    mysqli_stmt_execute($stmt);

    return mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    )? : null;
}

function isCropEditable(array $crop): bool {

    if((int) $crop["is_active"] != 1 || (int)$crop["farm_is_active"] != 1 || $crop["farm_status"] !== "approved"){

        return false;
    }

    return in_array(
        $crop["listing_verification_status"],
        [null, "draft", "rejected"],
        true
    ) && (
        $crop["listing_status"] === null ||
        $crop["listing_status"] === "unpublished"
    );
}

function getApprovedFarms(
    mysqli $conn,
    int $userId
): void {

    $farmerId = getCropFarmerId(
        $conn,
        $userId
    );

    $query ="
        SELECT
            id,
            farm_name,
            land_area,
            land_area_unit,
            soil_type,
            irrigation_type,
            village,
            district,
            state,
            pincode

        FROM farms

        WHERE farmer_id = ?

        AND verification_status = 'approved'

        AND is_active = 1

        ORDER BY farm_name ASC
    ";

    $stmt = mysqli_prepare($conn, $query);


    mysqli_stmt_bind_param($stmt, "i", $farmerId);

    mysqli_stmt_execute($stmt);

    $farms = $stmt
        ->get_result()
        ->fetch_all(MYSQLI_ASSOC);

    sendResponse(
        true,
        "Approved farms retrieved successfully",
        [
            "total_farms" => count($farms),
            "farms" => $farms
        ]
    );
}

function isValidCropDate($value): bool {

    if (!is_string($value)) {
        return false;
    }

    $date = DateTimeImmutable::createFromFormat(
        '!Y-m-d',
        $value
    );

    return $date !== false &&
        $date->format("Y-m-d") === $value;
}


function validateCropData(array $data): array {

    $errors = [];

    $farmId = filter_var(
        $data["farm_id"] ?? null,
        FILTER_VALIDATE_INT,
        ["options" => ["min_range" => 1]]
    );

    if ($farmId === false) {
        $errors["farm_id"] = "Select a valid farm";
    }


    // Crop category

    $categories = [
        "cereals",
        "pulses",
        "vegetables",
        "fruits",
        "oilseeds",
        "spices",
        "millets",
        "other"
    ];

    $category = $data["crop_category"] ?? "";

    if (!in_array($category, $categories, true)) {

        $errors["crop_category"] =
            "Invalid crop category";
    }


    // Required crop name

    $cropName = $data["crop_name"] ?? "";

    if (
        !is_string($cropName) ||
        strlen(trim($cropName)) < 2 ||
        strlen(trim($cropName)) > 100
    ) {

        $errors["crop_name"] =
            "Crop name must contain 2 to 100 characters";
    }


    // Optional text fields

    $optionalFields = [
        "crop_variety" => 100,
        "description" => 2000,
        "irrigation_type" => 100
    ];

    $optionalValues = [];

    foreach ($optionalFields as $field => $maxLength) {

        $value = $data[$field] ?? null;

        if ($value === null || $value === "") {

            $optionalValues[$field] = null;

        } elseif (
            !is_string($value) ||
            strlen(trim($value)) > $maxLength
        ) {

            $errors[$field] =
                "Invalid value for " . $field;

        } else {

            $optionalValues[$field] =
                trim($value) === ""
                    ? null
                    : trim($value);
        }
    }


    // Cultivation area

    $area = $data["cultivation_area"] ?? null;

    if (
        !is_numeric($area) ||
        !is_finite((float) $area) ||
        (float) $area < 0.0001 ||
        (float) $area > 99999999.9999
    ) {

        $errors["cultivation_area"] =
            "Enter a valid cultivation area";
    }


    // Area unit

    $unit = $data["land_area_unit"] ?? "";

    if (!in_array($unit, ["acre", "hectare"], true)) {

        $errors["land_area_unit"] =
            "Invalid land area unit";
    }


    // Farming method

    $method = $data["farming_method"]
        ?? "conventional";

    if (!in_array(
        $method,
        [
            "conventional",
            "organic",
            "mixed",
            "other"
        ],
        true
    )) {

        $errors["farming_method"] =
            "Invalid farming method";
    }


    // Cultivation dates

    $startDate =
        $data["cultivation_start_date"] ?? "";

    $harvestDate =
        $data["expected_harvest_date"] ?? "";

    if (!isValidCropDate($startDate)) {

        $errors["cultivation_start_date"] =
            "Invalid cultivation start date";
    }

    if (!isValidCropDate($harvestDate)) {

        $errors["expected_harvest_date"] =
            "Invalid expected harvest date";
    }

    if (
        isValidCropDate($startDate) &&
        isValidCropDate($harvestDate)
    ) {

        if ($harvestDate <= $startDate) {

            $errors["expected_harvest_date"] =
                "Harvest date must be after cultivation start";
        }

        $today = new DateTimeImmutable(
            "today",
            new DateTimeZone("Asia/Kolkata")
        );

        if ($harvestDate <= $today->format("Y-m-d")) {

            $errors["expected_harvest_date"] =
                "Expected harvest must be in the future";
        }
    }


    // Expected harvest quantity

    $yield = $data["expected_yield_kg"] ?? null;

    if (
        !is_numeric($yield) ||
        !is_finite((float) $yield) ||
        (float) $yield < 0.001 ||
        (float) $yield > 99999999999.999
    ) {

        $errors["expected_yield_kg"] =
            "Enter a valid expected harvest quantity";
    }


    if (!empty($errors)) {

        sendResponse(
            false,
            "Invalid crop information",
            ["errors" => $errors],
            422
        );
    }


    return [
        "farm_id" => $farmId,

        "crop_category" => $category,

        "crop_name" => trim($cropName),

        "crop_variety" =>$optionalValues["crop_variety"],

        "description" =>$optionalValues["description"],

        "cultivation_area" =>number_format((float) $area, 4, ".", ""),

        "land_area_unit" => $unit,

        "farming_method" => $method,

        "irrigation_type" =>$optionalValues["irrigation_type"],

        "cultivation_start_date" => $startDate,

        "expected_harvest_date" => $harvestDate,

        "expected_yield_kg" =>number_format((float) $yield, 3, ".", "")
    ];
}


function getApprovedOwnedFarmForUpdate(
    mysqli $conn,
    int $farmerId,
    int $farmId
): ?array {

    $query = "SELECT 
                    id, farm_name, land_area, land_area_unit 
                    FROM farms where id = ? AND farmer_id = ? 
                    AND verification_status = 'approved' AND is_active = 1 
                    FOR UPDATE";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "ii", $farmId, $farmerId);

    mysqli_stmt_execute($stmt);

    return mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    )? : null;
}

function getPeakAllocatedArea(
    mysqli $conn,
    int $farmId,
    string $startDate,
    string $endDate,
    int $excludeCropId = 0
): float {

    $query = "SELECT 
                cultivation_area, cultivation_start_date, expected_harvest_date
                FROM crops
                WHERE farm_id = ? AND is_active = 1 AND id != ?
                AND cultivation_status IN (
                    'planned',
                    'cultivating',
                    'harvest_ready'
                )

                AND cultivation_start_date <= ?

                AND expected_harvest_date >= ?";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "iiss", $farmId, $excludeCropId, $endDate, $startDate);

    mysqli_stmt_execute($stmt);

    $result = mysqli_stmt_get_result($stmt);
    
    $events = [];

   while ($crop = $result->fetch_assoc()) {

        // Restrict existing crop dates
        // to the requested cultivation period.

        $start = max(
            $startDate,
            $crop["cultivation_start_date"]
        );

        $end = min(
            $endDate,
            $crop["expected_harvest_date"]
        );

        // Convert area to integer units
        // for accurate four-decimal calculations.

        $areaUnits = (int) round(
            (float) $crop["cultivation_area"] * 10000
        );

        $endExclusive = (
            new DateTimeImmutable($end)
        )->modify("+1 day")->format("Y-m-d");

        $events[$start] = ($events[$start] ?? 0) + $areaUnits;

        $events[$endExclusive] = ($events[$endExclusive] ?? 0) - $areaUnits;
    }

    ksort($events);

    $current = 0;

    $peak = 0;

    foreach ($events as $change) {

        $current += $change;

        $peak = max($peak, $current);
    }

    return $peak / 10000;
}

function validateCropLandAllocation(
    mysqli $conn,
    array $farm,
    array $data,
    int $excludeCropId = 0
): array {

    // Verify that the land area units match.
    if ($farm["land_area_unit"] !== $data["land_area_unit"]) {
        return [
            "valid" => false,
            "message" => "Cultivation area unit must match farm area unit"
        ];
    }

    // Total registered farm area.
    $totalArea = (float) $farm["land_area"];

    // Requested cultivation area.
    $requestedArea = (float) $data["cultivation_area"];

    // Find maximum overlapping land allocation.
    $allocatedArea = getPeakAllocatedArea(
        $conn,
        (int) $farm["id"],
        $data["cultivation_start_date"],
        $data["expected_harvest_date"],
        $excludeCropId
    );

    // Convert decimal areas into integer units
    // to avoid floating-point precision errors.
    $totalUnits = (int) round($totalArea * 10000);

    $allocatedUnits = (int) round($allocatedArea * 10000);

    $requestedUnits = (int) round($requestedArea * 10000);

    // Calculate available land.
    $availableUnits = max(
        0,
        $totalUnits - $allocatedUnits
    );

    // Validate the requested cultivation area.
    $isValid = $requestedUnits > 0 &&
               $requestedUnits <= $availableUnits;

    return [
        "valid" => $isValid,

        "message" => $isValid
            ? "Land allocation valid"
            : "Requested cultivation area exceeds available land or is invalid",

        "total_area" => $totalUnits / 10000,

        "allocated_area" => $allocatedUnits / 10000,

        "available_area" => $availableUnits / 10000,

        "requested_area" => $requestedUnits / 10000,

        "unit" => $farm["land_area_unit"]
    ];
}
// create crop 

function createCrop(
    mysqli $conn,
    int $userId,
    array $input
): void {

    $farmerId = getCropFarmerId(
        $conn,
        $userId
    );

    $data = validateCropData($input);

    try {

        $conn->begin_transaction();

        $farm = getApprovedOwnedFarmForUpdate(
            $conn,
            $farmerId,
            $data["farm_id"]
        );

        if(!$farm){

            $conn->rollback();

            sendResponse(
                false,
                "Approved farm not found",
                null,
                404
            );
        }

        $allocation = validateCropLandAllocation(
            $conn,
            $farm,
            $data
        );

        if(!$allocation["valid"]){

            $conn->rollback();

            sendResponse(
                false,
                $allocation["message"],
                $allocation,
                422
            );
        }

        $query = "INSERT INTO crops (
                farm_id,
                crop_category,
                crop_name,
                crop_variety,
                description,
                cultivation_area,
                land_area_unit,
                farming_method,
                irrigation_type,
                cultivation_start_date,
                expected_harvest_date,
                expected_yield_kg) VALUES (
                     ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?
                )";
        
        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param(
            $stmt,
            "isssssssssss",
            $data["farm_id"],
            $data["crop_category"],
            $data["crop_name"],
            $data["crop_variety"],
            $data["description"],
            $data["cultivation_area"],
            $data["land_area_unit"],
            $data["farming_method"],
            $data["irrigation_type"],
            $data["cultivation_start_date"],
            $data["expected_harvest_date"],
            $data["expected_yield_kg"]
        );

        mysqli_stmt_execute($stmt);

        $cropId = $conn->insert_id;

        $conn->commit();

        sendResponse(
            true,
            "Crop draft created successfully",
            [
                "crop_id" => $cropId,
                "cultivation_status" => "planned",
                "verification_status" => "draft"
            ],
            201
        );
    } catch (Throwable $e) {

        $conn->rollback();

        error_log(
            "Create crop error: " . $e->getMessage()
        );

        sendResponse(
        false,
        "Unable to create Crop: " . $e->getMessage(),
        [
            "error" => $e->getMessage(),
            "file" => $e->getFile(),
            "line" => $e->getLine(),
            "code" => $e->getCode()
        ],
        500
    );
    }
}

function getCrops(
    mysqli $conn,
    int $userId
): void {

    $farmerId = getCropFarmerId(
        $conn,
        $userId
    );

    $query = "SELECT 
                c.*,
                
                f.farm_name,
                f.village,
                f.district,
                f.state,
                
                cl.id AS listing_id,
                cl.listing_title,
                cl.price_per_share,
                cl.total_shares,
                cl.sold_shares,
                cl.reserved_shares,
                cl.available_shares,
                cl.total_listing_value,
                cl.purchase_deadline,
                
                COALESCE(
                    cl.verification_status,
                    'draft'
                ) AS verification_status,

                COALESCE(
                    cl.listing_status,
                    'unpublished'
                ) AS listing_status,
                
                (
                    SELECT ci.id
                    FROM crop_images ci
                    WHERE ci.crop_id = c.id
                    ORDER BY ci.display_order, ci.id
                    LIMIT 1
                ) AS cover_image_id

            FROM crops c

            JOIN farms f
                ON c.farm_id = f.id

            LEFT JOIN crop_listings cl
                ON c.id = cl.crop_id

            WHERE f.farmer_id = ?

            ORDER BY
                c.is_active DESC,
                c.id DESC";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "i", $farmerId);

    mysqli_stmt_execute($stmt);

    $result =mysqli_stmt_get_result($stmt);
    
    
    // Initialize an empty array
    $crops = [];

    while ($row = $result->fetch_assoc()) {
        $crops[] = $row;
    }

    $stmt->close();
    sendResponse(
        true,
        "crops retrived successfully",
        [
            "total_crops" => count($crops),
            "crops" => $crops
        ]
    );
}

function getCropDetails(
    mysqli $conn,
    int $userId,
    int $cropId
): void {

    $farmerId = getCropFarmerId(
        $conn,
        $userId
    );

    $crop = getOwnedCrop(
        $conn,
        $farmerId,
        $cropId
    );

    if (!$crop) {

        sendResponse(
            false,
            "Crop not found",
            null,
            404
        );
    }


    // Retrieve listing information

    $stmt = $conn->prepare("
        SELECT *
        FROM crop_listings
        WHERE crop_id = ?
    ");

    $stmt->bind_param("i", $cropId);

    $stmt->execute();

    $listing = $stmt
        ->get_result()
        ->fetch_assoc();

    if ($listing) {
        unset($listing["reviewed_by"]);
    }


    // Retrieve crop images

    $stmt = $conn->prepare("
        SELECT
            id,
            crop_id,
            original_name,
            mime_type,
            file_size,
            caption,
            display_order,
            uploaded_at

        FROM crop_images

        WHERE crop_id = ?

        ORDER BY display_order, id
    ");

    $stmt->bind_param("i", $cropId);

    $stmt->execute();

    $images = $stmt
        ->get_result()
        ->fetch_all(MYSQLI_ASSOC);


    // Retrieve cultivation update count

    $stmt = $conn->prepare("
        SELECT COUNT(*) AS total_updates

        FROM cultivation_updates

        WHERE crop_id = ?

        AND is_visible = 1
    ");

    $stmt->bind_param("i", $cropId);

    $stmt->execute();

    $updates = $stmt
        ->get_result()
        ->fetch_assoc();


    sendResponse(
        true,
        "Crop details retrieved successfully",
        [
            "crop" => $crop,

            "listing" => $listing ?: null,

            "images" => $images,

            "total_updates" =>
                (int) $updates["total_updates"],

            "is_editable" =>
                isCropEditable($crop)
        ]
    );
}

function updateCrop(
    mysqli $conn,
    int $userId,
    array $input
): void {

    $farmerId = getCropFarmerId(
        $conn,
        $userId
    );

    $cropId = requireCropId($input);

    $data = validateCropData($input);

    try {

        $conn->begin_transaction();

        $farm = getApprovedOwnedFarmForUpdate(
            $conn,
            $farmerId,
            $data["farm_id"]
        );
        
        if(!$farm){

            $conn->rollback();

            sendResponse(
                false,
                "Approved farm not found",
                null,
                404
            );
        }

        $crop = getOwnedCrop(
            $conn,
            $farmerId,
            $cropId,
            true
        );

        if(!$crop){

            $conn->rollback();

            sendResponse(
                false,
                "Crop not found",
                null,
                404
            );
        }

        if(!isCropEditable($crop)){

            $conn->rollback();

            sendResponse(
                false,
                "This crop cannot be edited",
                null,
                409
            );
        }

        // prevent changing the parent farm 

        if( (int) $crop["farm_id"] !== $data["farm_id"] ){

            $conn->rollback();

            sendResponse(
                false,
                "The selected farm cannot be changed",
                null,
                422
            );
        }

        // exclude current crop from allocation 

        $allocation = validateCropLandAllocation(
            $conn,
            $farm,
            $data,
            $cropId
        );

        if(!$allocation["valid"]){

            $conn->rollback();

            sendResponse(
                false,
                $allocation["message"],
                $allocation,
                422
            );
        }

        // check existing listing deadline 

        $query = "SELECT purchase_deadline FROM crop_listings WHERE crop_id = ? FOR UPDATE";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param(
            $stmt,
            "i",
            $cropId
        );

        mysqli_stmt_execute($stmt);

        $listing = mysqli_fetch_assoc(
            mysqli_stmt_get_result($stmt)
        );

        if( $listing && substr(
            $listing["purchase_deadline"],
            0,
            10
        ) >= $data["expected_harvest_date"]){
            
            $conn->rollback();

            sendResponse(
                false,
                "Harvest date must be after the existing purchase deadline",
                null,
                422
            );
        }

        // update crop informateion 

        $query = "UPDATE crops

            SET

                crop_category = ?,
                crop_name = ?,
                crop_variety = ?,
                description = ?,
                cultivation_area = ?,
                land_area_unit = ?,
                farming_method = ?,
                irrigation_type = ?,
                cultivation_start_date = ?,
                expected_harvest_date = ?,
                expected_yield_kg = ?

            WHERE id = ?

            AND farm_id = ?";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param(
            $stmt,
            "sssssssssssii",
            $data["crop_category"],
            $data["crop_name"],
            $data["crop_variety"],
            $data["description"],
            $data["cultivation_area"],
            $data["land_area_unit"],
            $data["farming_method"],
            $data["irrigation_type"],
            $data["cultivation_start_date"],
            $data["expected_harvest_date"],
            $data["expected_yield_kg"],

            $cropId,

            $data["farm_id"]
        );

        mysqli_stmt_execute($stmt);

        $conn->commit();

        sendResponse(
            true,
            "Crop information updated successfully",
            ["crop_id" => $cropId]
        );
    }  catch (Throwable $e){

        $conn->rollback();

         error_log(
            "Update crop error: " . $e->getMessage()
        );

        sendResponse(
            false,
            "Unable to update crop information",
            null,
            500
        );
    }
}

function uploadCropImage(
    mysqli $conn,
    int $userId,
    array $data,
    array $files 
): void {

    $farmerId = getCropFarmerId(
        $conn,
        $userId
    );

    $cropId = requireCropId($data);

    // validate caption 

    $caption = $data["caption"] ?? null;

    if(
        $caption !== null &&
        (
            !is_string($caption) ||
            strlen(trim($caption)) > 255
        )
    ){

        sendResponse(
            false,
            "Invalid image caption",
            null,
            422
        );
    }

    $caption = $caption != null ? trim($caption) : null ;

    // validate uploaded file 

    if(!isset($files["file"]) || !is_array($files["file"])){
        sendResponse(
            false,
            "please select an image",
            null,
            422
        );
    }

    try {

        $image = validateCropImage($files["file"]);

    } catch (InvalidArgumentException $e) {

        sendResponse(
            false,
            $e->getMessage(),
            null,
            422
        );
    }

    $relativePath = null;

    try {

        $conn->begin_transaction();

        $crop = getOwnedCrop(
            $conn,
            $farmerId,
            $cropId,
            true
        );

        if(!$crop){

         $conn->rollback();
         sendResponse(
            false,
            "Crop not found",
            null,
            404
         );
        }

         // Check editing permission.

        if (!isCropEditable($crop)) {

            $conn->rollback();

            sendResponse(
                false,
                "Crop images cannot be modified",
                null,
                409
            );
        }

        // check existing image count and size 

        $query = " SELECT

                COUNT(*) AS total_images,

                COALESCE(
                    SUM(file_size),
                    0
                ) AS total_size,

                COALESCE(
                    MAX(display_order),
                    -1
                ) AS last_order

            FROM crop_images

            WHERE crop_id = ?";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param($stmt, "i", $cropId);

        mysqli_stmt_execute($stmt);

        $stats = mysqli_fetch_assoc(
            mysqli_stmt_get_result($stmt)
        );
        
        if(
            (int) $stats["total_images"] >= MAX_CROP_IMAGES
        ){

            $conn->rollback();
            sendResponse(
                false,
                "Maximim 5 images allowed",
                null,
                422
            );
        }

        if (
            (int) $stats["total_size"] +
            $image["file_size"]
            > MAX_CROP_TOTAL_IMAGE_SIZE
        ) {

            $conn->rollback();

            sendResponse(
                false,
                "Total image size limit exceeded",
                null,
                422
            );

            
        }

        $relativePath = storeCropImage(
            $cropId,
            $image
        );

        $displayOrder = (int) $stats["last_order"] + 1;

        $query = "INSERT INTO crop_images (

                crop_id,
                original_name,
                file_path,
                mime_type,
                file_size,
                caption,
                display_order

            ) VALUES (
                ?, ?, ?, ?, ?, ?, ?
            )";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param($stmt, "isssisi", $cropId, $image["original_name"], $relativePath, $image["mime_type"], $image["file_size"], $caption, $displayOrder);

        mysqli_stmt_execute($stmt);

        $imageId = $conn->insert_id;

        $conn->commit();

        sendResponse(
            true,
            "Crop image uploaded successfully",
            [
                "id" => $imageId,
                "crop_id" => $cropId,
                "original_name" => $image["original_name"],
                "mime_type" => $image["mime_type"],
                "file_size" => $image["file_size"],
                "caption" => $caption,
                "display_order" => $displayOrder
            ],
            201
        );
    } catch (Throwable $e){

        $conn->rollback();

        // Remove file if database insertion fails.

        if ($relativePath !== null) {

            $path = CROP_IMAGE_STORAGE_PATH .
                "/" .
                $relativePath;

            if (is_file($path)) {
                @unlink($path);
            }
        }


        error_log(
            "Crop image upload error: " .
            $e->getMessage()
        );

        sendResponse(
            false,
            "Unable to upload crop image",
            null,
            500
        );
    }
}

function viewCropImage(
    mysqli $conn,
    array $user,
    int $imageId
): void {

    if ($user["role"] === "admin") {

        $stmt = $conn->prepare("
            SELECT *
            FROM crop_images
            WHERE id = ?
        ");

        $stmt->bind_param(
            "i",
            $imageId
        );

    } elseif ($user["role"] === "farmer") {

        $farmerId = getCropFarmerId(
            $conn,
            (int) $user["id"]
        );

        $stmt = $conn->prepare("
            SELECT ci.*

            FROM crop_images ci

            JOIN crops c
                ON ci.crop_id = c.id

            JOIN farms f
                ON c.farm_id = f.id

            WHERE ci.id = ?

            AND f.farmer_id = ?
        ");

        $stmt->bind_param(
            "ii",
            $imageId,
            $farmerId
        );

    } else {

        sendResponse(
            false,
            "Access denied",
            null,
            403
        );
    }


    $stmt->execute();

    $image = $stmt
        ->get_result()
        ->fetch_assoc();


    if (!$image) {

        sendResponse(
            false,
            "Image not found",
            null,
            404
        );
    }


    try {

        $filePath = resolveCropImagePath(
            $image["file_path"]
        );

    } catch (RuntimeException $e) {

        sendResponse(
            false,
            "Image file not found",
            null,
            404
        );
    }


    if (!in_array(
        $image["mime_type"],
        ["image/jpeg", "image/png"],
        true
    )) {

        sendResponse(
            false,
            "Unsupported image type",
            null,
            415
        );
    }


    $handle = fopen($filePath, "rb");

    if ($handle === false) {

        sendResponse(
            false,
            "Unable to open image",
            null,
            500
        );
    }

    $stat = fstat($handle);

    if ($stat === false) {

        fclose($handle);

        sendResponse(
            false,
            "Unable to read image",
            null,
            500
        );
    }

    // Remove unwanted buffered output.
    while (ob_get_level() > 0) {
        if (!ob_end_clean()) {
            break;
        }
    }
    header(
        "Content-Type: " .
        $image["mime_type"]
    );

    header(
        "Content-Length: " .
        $stat["size"]
    );

    header(
        "Content-Disposition: inline"
    );

    header(
        "Cache-Control: private, no-store"
    );

    header(
        "X-Content-Type-Options: nosniff"
    );


    fpassthru($handle);

    fclose($handle);

    exit;
}

function deleteCropImage(
    mysqli $conn,
    int $userId,
    array $data
): void {

    $farmerId = getCropFarmerId(
        $conn,
        $userId
    );

    $imageId = filter_var(
        $data["image_id"] ?? null,
        FILTER_VALIDATE_INT,
        ["options" => ["min_range" => 1]]
    );

    if ($imageId === false) {

        sendResponse(
            false,
            "Invalid image ID",
            null,
            422
        );
    }


    // Identify the crop belonging to this image.

    $stmt = $conn->prepare("
        SELECT ci.crop_id

        FROM crop_images ci

        JOIN crops c
            ON ci.crop_id = c.id

        JOIN farms f
            ON c.farm_id = f.id

        WHERE ci.id = ?

        AND f.farmer_id = ?
    ");

    $stmt->bind_param(
        "ii",
        $imageId,
        $farmerId
    );

    $stmt->execute();

    $record = $stmt
        ->get_result()
        ->fetch_assoc();

    if (!$record) {

        sendResponse(
            false,
            "Image not found",
            null,
            404
        );
    }

    $cropId = (int) $record["crop_id"];


    try {

        $conn->begin_transaction();

        $crop = getOwnedCrop(
            $conn,
            $farmerId,
            $cropId,
            true
        );

        if (!$crop) {

            $conn->rollback();

            sendResponse(
                false,
                "Crop not found",
                null,
                404
            );
        }

        if (!isCropEditable($crop)) {

            $conn->rollback();

            sendResponse(
                false,
                "Crop images cannot be modified",
                null,
                409
            );
        }


        $stmt = $conn->prepare("
            SELECT file_path

            FROM crop_images

            WHERE id = ?

            AND crop_id = ?

            FOR UPDATE
        ");

        $stmt->bind_param(
            "ii",
            $imageId,
            $cropId
        );

        $stmt->execute();

        $image = $stmt
            ->get_result()
            ->fetch_assoc();

        if (!$image) {

            $conn->rollback();

            sendResponse(
                false,
                "Image not found",
                null,
                404
            );
        }


        $stmt = $conn->prepare("
            DELETE FROM crop_images

            WHERE id = ?

            AND crop_id = ?
        ");

        $stmt->bind_param(
            "ii",
            $imageId,
            $cropId
        );

        $stmt->execute();

        $conn->commit();

    } catch (Throwable $e) {

        $conn->rollback();

        error_log(
            "Delete crop image error: " .
            $e->getMessage()
        );

        sendResponse(
            false,
            "Unable to delete image",
            null,
            500
        );
    }


    // Remove physical file after successful commit.

    try {

        $path = resolveCropImagePath(
            $image["file_path"]
        );

        if (!unlink($path)) {

            error_log(
                "Unable to remove crop image: " .
                $path
            );
        }

    } catch (Throwable $e) {

        error_log(
            "Crop image cleanup error: " .
            $e->getMessage()
        );
    }


    sendResponse(
        true,
        "Crop image deleted successfully"
    );
}