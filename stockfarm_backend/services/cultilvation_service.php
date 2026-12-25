<?php

require_once __DIR__ . '/crop_service.php';

require_once __DIR__ . '/listing_service.php';

require_once __DIR__ . '/../helpers/crop_upload.php';

require_once __DIR__ . '/../helpers/response.php';

require_once __DIR__ . '/../config/config.php';

function validateCultivationUpdate(
    array $data
): array {

    $errors = [];

    $allowedTypes = [
        "general",
        "planting",
        "irrigation",
        "fertilization",
        "pest_control",
        "growth",
        "flowering",
        "harvesrt_preparation",
        "issue"
    ];

    $updateType = $data["update_type"] ?? "general";

    $title = $data["title"] ?? "";

    $description = $data["description"] ?? "";

    $progress = $data["Progrerss_percentage"] ?? null;

    // validate update type 

    if(!in_array(
        $updateType,
        $allowedTypes,
        true
    )){
        $errors["update_type"] = "Invalid cultivation update type";
    }

    // validate title 


    if (
        !is_string($title) ||
        strlen(trim($title)) < 3 ||
        strlen(trim($title)) > 150
    ) {

        $errors["title"] =
            "Title must contain 3 to 150 characters";
    }


    // Validate description.

    if (
        !is_string($description) ||
        strlen(trim($description)) < 10 ||
        strlen(trim($description)) > 2000
    ) {

        $errors["description"] =
            "Description must contain 10 to 2000 characters";
    }


    // Validate optional progress.

    if ($progress === "") {
        $progress = null;
    }
 if ($progress !== null) {

        $progress = filter_var(

            $progress,

            FILTER_VALIDATE_INT,

            [
                "options" => [
                    "min_range" => 0,
                    "max_range" => 100
                ]
            ]
        );

        if ($progress === false) {

            $errors["progress_percentage"] =
                "Progress must be between 0 and 100";
        }
    }


    if (!empty($errors)) {

        sendResponse(
            false,
            "Invalid cultivation update",
            ["errors" => $errors],
            422
        );
    }


    return [

        "update_type" => $updateType,

        "title" => trim($title),

        "description" => trim($description),

        "progress_percentage" => $progress
    ];
}

function addCultivationUpdate(
    mysqli $conn,
    int $userId,
    array $input,
    array $files
): void {

    $farmerId = getCropFarmerId(
        $conn,
        $userId
    );

    $cropId = requireCropId($input);

    $data = validateCultivationUpdate($input);

    $image = null;

    $relativePath = null;

     // Optional photograph.

    if (isset($files["file"])) {

        if (!is_array($files["file"])) {

            sendResponse(
                false,
                "Invalid image upload",
                null,
                422
            );
        }

        if (
            ($files["file"]["error"] ?? null)
            !== UPLOAD_ERR_NO_FILE
        ) {

            try {

                $image = validateCropImage(
                    $files["file"]
                );

                if (
                    $image["file_size"]
                    > MAX_CROP_UPDATE_IMAGE_SIZE
                ) {

                    throw new InvalidArgumentException(
                        "Update image must not exceed 5 MB"
                    );
                }

            } catch (InvalidArgumentException $e) {

                sendResponse(
                    false,
                    $e->getMessage(),
                    null,
                    422
                );
            }
        }
    }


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

        if(
            (int) $crop["is_active"] !== 1 || 
            !in_array(
                $crop["cultivation_status"],
                [
                    "planned",
                    "cultivating",
                    "harvest_ready"
                ],
                true
            )
        ){
            $conn->rollback();

            sendResponse(
                false,
                "Cultivation Updates are not allowed for this crop",
                null,
                409
            );
        }

        // require an approved listing 

        $query = "SELECT verification_status FROM crop_listings WHERE crop_id = ? FOR UPDATE";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param($stmt, "i", $cropId);

        mysqli_stmt_execute($stmt);

        $listing = mysqli_fetch_assoc(
            mysqli_stmt_get_result($stmt)
        );

        if(
            !$listing || $listing["verification_status"] !== "approved"
        ){

            $conn->rollback();
            sendResponse(
                false,
                "An approved crop listing is required",
                null,
                409
            );
        }

        // store optional image 

        $mimeType = null;
        $imageSize = null;

        if($image != null){

            $relativePath = storeCultivationImage(
                $cropId,
                $image
            );

            $mimeType = $image["mime_type"];

            $imageSize = $image["file_size"];
        }

        // insert cultivation update 

        $query = "INSERT INTO cultivation_updates (

                crop_id,
                update_type,
                title,
                description,
                progress_percentage,
                image_path,
                image_mime_type,
                image_size

            ) VALUES (
                ?, ?, ?, ?, ?, ?, ?, ?
            )";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param(
            $stmt,
            "isssissi",

            $cropId,
            $data["update_type"],
            $data["title"],
            $data["description"],
            $data["progress_percentage"],
            $relativePath,
            $mimeType,
            $imageSize
        );

        mysqli_stmt_execute($stmt);

        $updateId = $conn->insert_id;

        $conn->commit();

        sendResponse(
            true,
            "cultivation update published successfully",
            [
                "id" => $updateId,

                "crop_id" => $cropId,

                "update_type" => $data["update_type"],

                "title" => $data["title"],

                "description" => $data["description"],

                "progress_percentage" => $data["progress_percentage"],

                "has_image" => $relativePath !== null
            ],
            201
        );
    } catch (Throwable $e){

        $conn->rollback();

        if ($relativePath !== null) {

            $path =
                CROP_UPDATE_STORAGE_PATH .
                "/" .
                $relativePath;

            if (is_file($path)) {
                @unlink($path);
            }
        }

        error_log(
            "Cultivation update error: " .
            $e->getMessage()
        );

        sendResponse(
            false,
            "Unable to publish cultivation update",
            null,
            500
        );
    }
}


function getCultivationUpdates(
    mysqli $conn,
    int $userId,
    int $cropId,
    int $page = 1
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


    // Pagination configuration.

    $limit = 20;

    $offset = ($page - 1) * $limit;


    // Retrieve total number of updates.

    $stmt = $conn->prepare("
        SELECT COUNT(*) AS total_updates

        FROM cultivation_updates

        WHERE crop_id = ?
    ");

    $stmt->bind_param("i", $cropId);

    $stmt->execute();

    $total = (int) $stmt
        ->get_result()
        ->fetch_assoc()["total_updates"];


    // Retrieve timeline records.

    $stmt = $conn->prepare("
        SELECT

            id,

            crop_id,

            update_type,

            title,

            description,

            progress_percentage,

            CASE
                WHEN image_path IS NOT NULL
                THEN 1
                ELSE 0
            END AS has_image,

            created_at

        FROM cultivation_updates

        WHERE crop_id = ?

        ORDER BY created_at DESC, id DESC

        LIMIT ?

        OFFSET ?
    ");

    $stmt->bind_param(

        "iii",

        $cropId,

        $limit,

        $offset
    );

    $stmt->execute();

    $result = $stmt->get_result();

    $updates = [];


    while ($update = $result->fetch_assoc()) {

        $update["id"] =
            (int) $update["id"];

        $update["crop_id"] =
            (int) $update["crop_id"];

        $update["has_image"] =
            (bool) $update["has_image"];

        $update["progress_percentage"] =
            $update["progress_percentage"] !== null

                ? (int) $update["progress_percentage"]

                : null;

        $updates[] = $update;
    }


    // Retrieve latest reported progress.

    $stmt = $conn->prepare("
        SELECT progress_percentage

        FROM cultivation_updates

        WHERE crop_id = ?

        AND progress_percentage IS NOT NULL

        ORDER BY created_at DESC, id DESC

        LIMIT 1
    ");

    $stmt->bind_param("i", $cropId);

    $stmt->execute();

    $progressRecord = $stmt
        ->get_result()
        ->fetch_assoc();

    $latestProgress = $progressRecord

        ? (int) $progressRecord["progress_percentage"]

        : null;


    sendResponse(
        true,
        "Cultivation updates retrieved successfully",
        [

            "crop_id" => $cropId,

            "cultivation_status" => $crop["cultivation_status"],

            "latest_progress" =>
                $latestProgress,

            "total_updates" => $total,

            "page" => $page,

            "per_page" => $limit,

            "total_pages" =>
                (int) ceil($total / $limit),

            "has_more" =>
                ($offset + count($updates)) < $total,

            "updates" => $updates
        ]
    );
}

function viewCultivationUpdateImage(
    mysqli $conn,
    array $user,
    int $updateId
): void {

    if($user["role"] === "admin"){

        $query = "SELECT

                image_path,
                image_mime_type

            FROM cultivation_updates

            WHERE id = ?";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param($stmt, "i", $updateId);
    } elseif($user["role"] === "farmer"){

        $farmerId = getCropFarmerId(
            $conn,
            $user["id"]
        );

        $query = "SELECT

                cu.image_path,

                cu.image_mime_type

            FROM cultivation_updates cu

            JOIN crops c
                ON cu.crop_id = c.id

            JOIN farms f
                ON c.farm_id = f.id

            WHERE cu.id = ?

            AND f.farmer_id = ?";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param($stmt, "ii", $updateId, $farmerId);
    } else{

        sendResponse(
            false,
            "Access denied",
            null,
            403
        );
    }

    mysqli_stmt_execute($stmt);

    $update = mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    );

    if (
        !$update ||
        empty($update["image_path"])
    ) {

        sendResponse(
            false,
            "Cultivation image not found",
            null,
            404
        );
    }

     try {

        $filePath = resolveCultivationImagePath(
            $update["image_path"]
        );

    } catch (RuntimeException $e) {

        sendResponse(
            false,
            "Cultivation image file not found",
            null,
            404
        );
    }

    
    $mimeType =
        $update["image_mime_type"];

    if (!in_array(
        $mimeType,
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

    // Clear any unwanted PHP output
    while (ob_get_level() > 0) {
        ob_end_clean();
    }



    header("Content-Type: " . $mimeType);

    header(
        "Content-Length: " . $stat["size"]
    );

    header("Content-Disposition: inline");

    header("Cache-Control: private, no-store");

    header("X-Content-Type-Options: nosniff");


    fpassthru($handle);

    fclose($handle);

    exit;
}


function isValidCultivationTransition(
    string $currentStatus,
    string $newStatus
): bool {

    $allowedTransitions = [

        "planned" => [
            "cultivating"
        ],

        "cultivating" => [
            "harvest_ready"
        ],

        "harvest_ready" => [],

        "harvested" => [],

        "completed" => [],

        "failed" => [],

        "cancelled" => []
    ];


    return in_array(

        $newStatus,

        $allowedTransitions[$currentStatus] ?? [],

        true
    );
}


function updateCultivationStatus(
    mysqli $conn,
    int $userId,
    array $data
): void {

    $farmerId = getCropFarmerId(
        $conn,
        $userId
    );

    $cropId = requireCropId($data);

    $newStatus =
        $data["cultivation_status"] ?? "";

    $remarks =
        $data["remarks"] ?? "";


    // Validate requested status.

    if (!in_array(
        $newStatus,
        ["cultivating", "harvest_ready"],
        true
    )) {

        sendResponse(
            false,
            "Invalid requested cultivation status",
            null,
            422
        );
    }


    // Validate optional remarks.

    if (
        !is_string($remarks) ||
        strlen(trim($remarks)) > 2000
    ) {

        sendResponse(
            false,
            "Invalid cultivation remarks",
            null,
            422
        );
    }

    $remarks = trim($remarks);


    try {

        $conn->begin_transaction();


        // Lock and retrieve crop.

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


        // Check crop and farm eligibility.

        if (
            (int) $crop["is_active"] !== 1 ||
            (int) $crop["farm_is_active"] !== 1 ||
            $crop["farm_status"] !== "approved"
        ) {

            $conn->rollback();

            sendResponse(
                false,
                "Crop or farm is not eligible",
                null,
                409
            );
        }


        $currentStatus =
            $crop["cultivation_status"];


        // Validate lifecycle transition.

        if (!isValidCultivationTransition(

            $currentStatus,

            $newStatus

        )) {

            $conn->rollback();

            sendResponse(
                false,
                "Invalid cultivation status transition",
                [
                    "current_status" => $currentStatus,

                    "requested_status" => $newStatus
                ],
                409
            );
        }


        // Retrieve associated listing.

        $stmt = $conn->prepare("
            SELECT *

            FROM crop_listings

            WHERE crop_id = ?

            FOR UPDATE
        ");

        $stmt->bind_param("i", $cropId);

        $stmt->execute();

        $listing = $stmt
            ->get_result()
            ->fetch_assoc();


        if (
            !$listing ||
            $listing["verification_status"] !== "approved"
        ) {

            $conn->rollback();

            sendResponse(
                false,
                "An approved crop listing is required",
                null,
                409
            );
        }


        // Prevent premature cultivation start.

        $today = getListingCurrentTime()
            ->format("Y-m-d");

        if (
            $newStatus === "cultivating" &&
            $today < $crop["cultivation_start_date"]
        ) {

            $conn->rollback();

            sendResponse(
                false,
                "Scheduled cultivation date has not arrived",
                null,
                422
            );
        }


        // Update cultivation status.

        $stmt = $conn->prepare("
            UPDATE crops

            SET cultivation_status = ?

            WHERE id = ?

            AND cultivation_status = ?

            AND is_active = 1
        ");

        $stmt->bind_param(

            "sis",

            $newStatus,

            $cropId,

            $currentStatus
        );

        $stmt->execute();

        if ($stmt->affected_rows !== 1) {

            $conn->rollback();

            sendResponse(
                false,
                "Cultivation status conflict",
                null,
                409
            );
        }


        $listingStatus =
            $listing["listing_status"];

        $progress = null;


        // Prepare automatic timeline entry.

        if ($newStatus === "cultivating") {

            $title = "Cultivation started";

            $description =
                "The farmer has started cultivation.";

        } else {

            $title = "Crop ready for harvesting";

            $description =
                "The crop has reached the harvest-ready stage.";

            $progress = 100;


            // Close listing for new purchases.

            if (in_array(

                $listingStatus,

                ["published", "paused", "sold_out"],

                true

            )) {

                $listingId = (int) $listing["id"];

                $stmt = $conn->prepare("
                    UPDATE crop_listings

                    SET

                        listing_status = 'closed',

                        closed_at = NOW()

                    WHERE id = ?
                ");

                $stmt->bind_param(
                    "i",
                    $listingId
                );

                $stmt->execute();

                $listingStatus = "closed";
            }
        }


        // Append farmer remarks.

        if ($remarks !== "") {

            $description .= "\n\n" . $remarks;
        }


        // Create automatic timeline record.

        $updateType = "status_change";

        $stmt = $conn->prepare("
            INSERT INTO cultivation_updates (

                crop_id,

                update_type,

                title,

                description,

                progress_percentage

            ) VALUES (
                ?, ?, ?, ?, ?
            )
        ");

        $stmt->bind_param(

            "isssi",

            $cropId,

            $updateType,

            $title,

            $description,

            $progress
        );

        $stmt->execute();

        $updateId = $conn->insert_id;


        // Commit all operations together.

        $conn->commit();


        sendResponse(
            true,
            "Cultivation status updated successfully",
            [

                "crop_id" => $cropId,

                "previous_status" =>
                    $currentStatus,

                "cultivation_status" =>
                    $newStatus,

                "listing_status" =>
                    $listingStatus,

                "update_id" =>
                    $updateId
            ]
        );

    } catch (Throwable $e) {

        $conn->rollback();

        error_log(
            "Cultivation status error: " .
            $e->getMessage()
        );

        sendResponse(
            false,
            "Unable to update cultivation status",
            null,
            500
        );
    }
}

