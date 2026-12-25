<?php

require_once __DIR__ . '/crop_service.php';

require_once __DIR__ . '/../config/config.php';

require_once __DIR__ . '/../helpers/response.php';

function getListingCurrentTime(): DateTimeImmutable {

    return new DateTimeImmutable(
        "now",
        new DateTimeZone("Asia/Kolkata")
    );
}

function isValidPurchaseDeadline(
    $value
): bool {

    if(!is_string($value)){
        return false;
    }
    
    $date = DateTimeImmutable::createFromFormat(
        '!Y-m-d H:i:s',
        $value,
        new DateTimeZone("Asia/Kolkata")
    );

    return $date !== false && $date->format("Y-m-d H:i:s") === $value;
}

function validateListingdata(
    array $data
): array {

    $errors = [];

    // listing title 

    $title = $data["listing_title"] ?? "";

    if(
        !is_string($title) ||
        strlen(trim($title)) < 3 ||
        strlen(trim($title)) > 180
    ){

        $erros["listing_title"] = "Listing title must contain 3 to 180 characters";
    }

    // price per shar 

    $price = $data["price_per_share"] ?? null;

    if(
        !is_numeric($price) ||
        !is_finite((float) $price) ||
        (float) $price < 1 ||
        (float) $price >  9999999999.99
    ){

        $errors["price_per_share"] = "Enter a valid share price of at least 1";
    }  elseif (!preg_match(
        '/^\d+(\.\d{1,2})?$/D',
        (string) $price
    )) {

        $errors["price_per_share"] =
            "Price can contain at most two decimal places";
    }

    
    // Purchase deadline.

    $deadline = $data["purchase_deadline"] ?? "";

    if (!isValidPurchaseDeadline($deadline)) {

        $errors["purchase_deadline"] =
            "Invalid purchase deadline";

    } elseif (
        $deadline <=
        getListingCurrentTime()->format("Y-m-d H:i:s")
    ) {

        $errors["purchase_deadline"] =
            "Purchase deadline must be in the future";
    }


    if (!empty($errors)) {

        sendResponse(
            false,
            "Invalid listing information",
            ["errors" => $errors],
            422
        );
    }


    return [

        "listing_title" => trim($title),

        "price_per_share" => number_format(
            (float) $price,
            2,
            ".",
            ""
        ),

        "purchase_deadline" => $deadline
    ];
}

function saveCropListing(
    mysqli $conn,
    int $userId,
    array $input
): void{

    $farmerId = getCropFarmerId(
        $conn,
        $userId
    );

    $cropId = requireCropId($input);

    $data = validateListingdata($input);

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

        if(!isCropEditable($crop)){

            $conn->rollback();

            sendResponse(
                false,
                "This listing cannot be edited",
                null,
                409
            );
        }

        // deadline must be before harvest date 

        if(
            substr(
                $data["purchase_deadline"],
                0,
                10
            ) >= $crop["expected_harvest_date"]
        ){
            $conn->rollback();

            sendResponse(
                false,
                "Purchase deadline must be before expected harvest date",
                null,
                422
            );
        }

        // check whetehe listing already exists \

        $query = "SELECT id, sold_shares, reserved_shares FROM crop_listings WHERE crop_id = ? FOR UPDATE";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param($stmt, "i", $cropId);

        mysqli_stmt_execute($stmt);

        $listing = mysqli_fetch_assoc(
            mysqli_stmt_get_result($stmt)
        );

        if($listing){

            if(
                (int) $listing["sold_shares"] > 0 || (int) $listing["reserved_shares"] > 0
            ){
                $conn->rollback();

                sendResponse(
                    false,
                    "Listing has existing share transactions",
                    null,
                    409
                );
            }

            // update existing listing 

            $listingId = (int)$listing["id"];

            $query = "UPDATE crop_listings SET listing_title = ?, price_per_share = ?, purchase_deadline = ? WHERE id = ?";

            $stmt = mysqli_prepare($conn, $query);

            mysqli_stmt_bind_param(
                $stmt,
                "sssi",

                $data["listing_title"],
                $data["price_per_share"],
                $data["purchase_deadline"],
                $listingId
            );

            mysqli_stmt_execute($stmt);

            $statusCode = 200;
        } else {

            // create new listing 

            $totalShares = TOTAL_CROP_SHARES;

            $query = "INSERT INTO crop_listings (
                        crop_id,
                        listing_title,
                        total_shares,
                        price_per_share,
                        purchase_deadline
                        ) VALUES(
                        
                            ?,?,?,?,?
                        )";

            $stmt = mysqli_prepare($conn, $query);

            mysqli_stmt_bind_param(
                $stmt,
                "isiss",
                $cropId,
                $data["listing_title"],
                $totalShares,
                $data["price_per_share"],
                $data["purchase_deadline"]
            );

            mysqli_stmt_execute($stmt);

            $listingId = $conn->insert_id;

            $statusCode = 201;
        }

        // retrive generated database values 

        $query = " SELECT

                id,
                crop_id,
                listing_title,
                total_shares,
                sold_shares,
                reserved_shares,
                available_shares,
                price_per_share,
                total_listing_value,
                currency,
                purchase_deadline,
                verification_status,
                listing_status

            FROM crop_listings

            WHERE id = ?"
        ;
        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param($stmt, "i", $listingId);

        mysqli_stmt_execute($stmt);

        $savedListing = mysqli_fetch_assoc(
            mysqli_stmt_get_result($stmt)
        );

        $conn->commit();

        sendResponse(
            true,
            "Share listing saved successfully",
            $savedListing,
            $statusCode
        );
    } catch (Throwable $e) {

        $conn->rollback();

        error_log(
            "Save listing error: " .
            $e->getMessage()
        );

        sendResponse(
            false,
            "Unable to save share listing",
            null,
            500
        );
    }
}

function validateListingForSubmission(
    mysqli $conn,
    array $crop,
    ?array $listing
): array {

    $errors = [];

    $cropId = (int)$crop["id"];

    $now = getListingCurrentTime();

    if(
        $crop["farm_status"] !== "approved" || (int)$crop["farm_is_active"] !== 1
    ) {
        $errors["farm"] = "An active approved farm is required";
    }

    if (!in_array(
        $crop["cultivation_status"],
        ["planned", "cultivating"],
        true
    )) {

        $errors["cultivation_status"] =
            "Crop is not eligible for listing";
    }

    if(
        $crop["expected_harvest_date"] <= $now->format("Y-m-d")
    ){
        $errors["expected_harvest_date"] = "Expected harvest must be in future";
    }

    if(!$listing){

        $errors["listing"] = "Complete share configuration";
    
    } else {

        if(
            (int)$listing["total_shares"] !== TOTAL_CROP_SHARES
        ){
            $errors["total_shares"] = "Invalid total shares";
        }

        if(
            (float) $listing["price_per_share"] < 1
        ){

            $errors["price_per_share"] = "Invalid share price";
        }
        if (
            $listing["purchase_deadline"]
            <= $now->format("Y-m-d H:i:s")
        ) {

            $errors["purchase_deadline"] =
                "Purchase deadline has expired";
        }

        if (
            substr(
                $listing["purchase_deadline"],
                0,
                10
            ) >= $crop["expected_harvest_date"]
        ) {

            $errors["purchase_deadline"] =
                "Purchase deadline must be before harvest";
        }
        if (
            (int) $listing["sold_shares"] > 0 ||
            (int) $listing["reserved_shares"] > 0
        ) {

            $errors["shares"] =
                "Listing has existing share transactions";
        }
    } 

    // check crop Photographs 

    $query = "SELECT file_path FROM crop_images WHERE crop_id = ?";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "i", $cropId);

    mysqli_stmt_execute($stmt);

    $result = mysqli_stmt_get_result($stmt);

    $validImages = 0;

    $missingImages = 0;

    while($image = $result->fetch_assoc()){

        try{
            
            resolveCropImagePath(
                $image["file_path"]
            );
            $validImages++;
        } catch (RuntimeException $e){

            $missingImages++;
        }
    }

    if ($validImages < 1) {

        $errors["images"] =
            "Upload at least one crop photograph";
    }

    if ($missingImages > 0) {

        $errors["images"] =
            "Remove missing image records and upload valid photographs";
    }


    return $errors;
}

function submitCropListing(
    mysqli $conn,
    int $userId,
    array $data
): void {

    $farmerId = getCropFarmerId(
        $conn,
        $userId
    );

    $cropId = requireCropId($data);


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
                "This crop cannot be submitted",
                null,
                409
            );
        }


        $stmt = $conn->prepare("
            SELECT *

            FROM crop_listings

            WHERE crop_id = ?

            FOR UPDATE
        ");

        $stmt->bind_param(
            "i",
            $cropId
        );

        $stmt->execute();

        $listing = $stmt
            ->get_result()
            ->fetch_assoc();


        $errors = validateListingForSubmission(
            $conn,
            $crop,
            $listing ?: null
        );


        // Recheck land allocation.

        $farm = getApprovedOwnedFarmForUpdate(
            $conn,
            $farmerId,
            (int) $crop["farm_id"]
        );

        if (!$farm) {

            $errors["farm"] =
                "Approved farm is no longer available";

        } else {

            $allocation = validateCropLandAllocation(
                $conn,
                $farm,
                $crop,
                $cropId
            );

            if (!$allocation["valid"]) {

                $errors["cultivation_area"] =
                    $allocation["message"];
            }
        }


        if (!empty($errors)) {

            $conn->rollback();

            sendResponse(
                false,
                "Complete all listing requirements",
                ["errors" => $errors],
                422
            );
        }


        $listingId = (int) $listing["id"];


        $stmt = $conn->prepare("
            UPDATE crop_listings

            SET

                verification_status = 'pending',

                listing_status = 'unpublished',

                submitted_at = NOW(),

                reviewed_by = NULL,

                reviewed_at = NULL,

                review_remarks = NULL

            WHERE id = ?

            AND verification_status IN (
                'draft',
                'rejected'
            )
        ");

        $stmt->bind_param(
            "i",
            $listingId
        );

        $stmt->execute();

        if ($stmt->affected_rows !== 1) {

            $conn->rollback();

            sendResponse(
                false,
                "Listing submission conflict",
                null,
                409
            );
        }


        $conn->commit();

        sendResponse(
            true,
            "Listing submitted for verification",
            [
                "crop_id" => $cropId,
                "listing_id" => $listingId,
                "verification_status" => "pending",
                "listing_status" => "unpublished"
            ]
        );

    } catch (Throwable $e) {

        $conn->rollback();

        error_log(
            "Submit listing error: " .
            $e->getMessage()
        );

        sendResponse(
            false,
            "Unable to submit listing",
            null,
            500
        );
    }
}

function deactivateCrop(
    mysqli $conn,
    int $userId,
    array $data
): void {

    $farmerId = getCropFarmerId(
        $conn,
        $userId
    );

    $cropId = requireCropId($data);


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
                "This crop cannot be deactivated",
                null,
                409
            );
        }


        $stmt = $conn->prepare("
            SELECT
                id,
                sold_shares,
                reserved_shares

            FROM crop_listings

            WHERE crop_id = ?

            FOR UPDATE
        ");

        $stmt->bind_param(
            "i",
            $cropId
        );

        $stmt->execute();

        $listing = $stmt
            ->get_result()
            ->fetch_assoc();


        if (
            $listing &&
            (
                (int) $listing["sold_shares"] > 0 ||
                (int) $listing["reserved_shares"] > 0
            )
        ) {

            $conn->rollback();

            sendResponse(
                false,
                "Crop has existing share transactions",
                null,
                409
            );
        }


        // Cancel commercial listing if present.

        if ($listing) {

            $listingId = (int) $listing["id"];

            $stmt = $conn->prepare("
                UPDATE crop_listings

                SET
                    listing_status = 'cancelled',

                    closed_at = NOW()

                WHERE id = ?
            ");

            $stmt->bind_param(
                "i",
                $listingId
            );

            $stmt->execute();
        }


        // Deactivate crop.

        $stmt = $conn->prepare("
            UPDATE crops

            SET
                is_active = 0,

                cultivation_status = 'cancelled'

            WHERE id = ?

            AND is_active = 1
        ");

        $stmt->bind_param(
            "i",
            $cropId
        );

        $stmt->execute();


        $conn->commit();

        sendResponse(
            true,
            "Crop deactivated successfully",
            [
                "crop_id" => $cropId,
                "is_active" => false
            ]
        );

    } catch (Throwable $e) {

        $conn->rollback();

        error_log(
            "Deactivate crop error: " .
            $e->getMessage()
        );

        sendResponse(
            false,
            "Unable to deactivate crop",
            null,
            500
        );
    }
}

function changeCropListingStatus(
    mysqli $conn,
    int $userId,
    array $data,
    string $action
): void {

    $farmerId = getCropFarmerId(
        $conn,
        $userId
    );

    $cropId = requireCropId($data);


    if (!in_array(
        $action,
        ["pause", "resume"],
        true
    )) {

        sendResponse(
            false,
            "Invalid listing action",
            null,
            422
        );
    }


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


        $stmt = $conn->prepare("
            SELECT *

            FROM crop_listings

            WHERE crop_id = ?

            FOR UPDATE
        ");

        $stmt->bind_param(
            "i",
            $cropId
        );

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
                "Approved listing required",
                null,
                409
            );
        }


        $currentStatus =
            $listing["listing_status"];


        if ($action === "pause") {

            if ($currentStatus !== "published") {

                $conn->rollback();

                sendResponse(
                    false,
                    "Only published listings can be paused",
                    null,
                    409
                );
            }

            $newStatus = "paused";

        } else {

            if ($currentStatus !== "paused") {

                $conn->rollback();

                sendResponse(
                    false,
                    "Only paused listings can be resumed",
                    null,
                    409
                );
            }


            // Recheck crop and farm eligibility.

            if (
                (int) $crop["is_active"] !== 1 ||
                (int) $crop["farm_is_active"] !== 1 ||
                $crop["farm_status"] !== "approved"
            ) {

                $conn->rollback();

                sendResponse(
                    false,
                    "Crop or farm is no longer eligible",
                    null,
                    409
                );
            }


            if (!in_array(
                $crop["cultivation_status"],
                ["planned", "cultivating"],
                true
            )) {

                $conn->rollback();

                sendResponse(
                    false,
                    "Crop is no longer eligible for purchases",
                    null,
                    409
                );
            }


            // Check purchase deadline.

            $now = getListingCurrentTime()
                ->format("Y-m-d H:i:s");

            if (
                $listing["purchase_deadline"] <= $now
            ) {

                $conn->rollback();

                sendResponse(
                    false,
                    "Purchase deadline has expired",
                    null,
                    409
                );
            }


            // Check available shares.

            if (
                (int) $listing["available_shares"] <= 0
            ) {

                $conn->rollback();

                sendResponse(
                    false,
                    "No shares are available",
                    null,
                    409
                );
            }

            $newStatus = "published";
        }


        $listingId = (int) $listing["id"];


        $stmt = $conn->prepare("
            UPDATE crop_listings

            SET listing_status = ?

            WHERE id = ?

            AND listing_status = ?
        ");

        $stmt->bind_param(
            "sis",
            $newStatus,
            $listingId,
            $currentStatus
        );

        $stmt->execute();


        if ($stmt->affected_rows !== 1) {

            $conn->rollback();

            sendResponse(
                false,
                "Listing status conflict",
                null,
                409
            );
        }


        $conn->commit();


        sendResponse(
            true,

            $action === "pause"
                ? "Listing paused successfully"
                : "Listing resumed successfully",

            [
                "crop_id" => $cropId,
                "listing_id" => $listingId,
                "listing_status" => $newStatus
            ]
        );

    } catch (Throwable $e) {

        $conn->rollback();

        error_log(
            "Listing status error: " .
            $e->getMessage()
        );

        sendResponse(
            false,
            "Unable to change listing status",
            null,
            500
        );
    }
}

