<?php

require_once __DIR__ . "/../helpers/response.php";

require_once __DIR__ . "/../helpers/validation.php";

require_once __DIR__ . "/../helpers/farm_upload.php";

function getFarmFarmerid(
    mysqli $conn,
    int $userId
): int {

    $query = "SELECT id FROM farmer_profiles WHERE user_id = ? AND verification_status = 'verified'";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "i", $userId);

    mysqli_stmt_execute($stmt);

    $profile = mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    );

    mysqli_stmt_close($stmt);

    if(!$profile){

        sendResponse(
            false,
            "verified farmer profile required",
            null,
            403
        );
    }

    return (int)$profile["id"];
}

function getOwnedFarm(
    mysqli $conn,
    int $farmerId,
    int $farmId,
    bool $lock = false
): ?array {

    $query = "SELECT * FROM farms WHERE id = ? AND farmer_id = ?";

    $stmt = mysqli_prepare($conn, $query);

    if ($lock) {

        $query .= " FOR UPDATE";
    }

    mysqli_stmt_bind_param($stmt, "ii", $farmId, $farmerId);

    mysqli_stmt_execute($stmt);

    $farm = mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    );

    mysqli_stmt_close($stmt);

    return $farm ?: null;
}

function isFarmEditable(array $farm): bool {

    return 
        (int)$farm["is_active"] === 1 &&

        in_array(
            $farm["verification_status"],
            ["draft", "rejected"],
            true
        );
}

function requireFarmId(array $data): int {

    $farmId = filter_var(
        $data["farm_id"] ?? null,
        FILTER_VALIDATE_INT,
        ["options" => ["min_range" => 1]]
    );

    if ($farmId === false) {

        sendResponse(
            false,
            "Invalid farm ID",
            null,
            422
        );
    }

    return $farmId;
}

function validateFarmData(array $data): array {

    $errors = [];

    $validated = [];


    // Required text fields

    $requiredTextFields = [

        "farm_name" => [2, 150],

        "village" => [2, 100],

        "district" => [2, 100],

        "state" => [2, 100]
    ];


    foreach ($requiredTextFields as $field => $limits) {

        $value = $data[$field] ?? null;

        if (!is_string($value)) {

            $errors[$field] = "This field is required";

            continue;
        }

        $value = trim($value);

        if (
            strlen($value) < $limits[0] ||
            strlen($value) > $limits[1]
        ) {

            $errors[$field] = "Invalid field length";

            continue;
        }

        $validated[$field] = $value;
    }


    // Optional text fields

    $optionalTextFields = [

        "description" => 2000,

        "soil_type" => 100,

        "irrigation_type" => 100
    ];


    foreach ($optionalTextFields as $field => $maxLength) {

        $value = $data[$field] ?? null;

        if ($value === null) {

            $validated[$field] = null;

            continue;
        }

        if (
            !is_string($value) ||
            strlen(trim($value)) > $maxLength
        ) {

            $errors[$field] = "Invalid field value";

            continue;
        }

        $validated[$field] = trim($value) ?: null;
    }


    // Land area

    $landArea = $data["land_area"] ?? null;

    if (
        !is_numeric($landArea) ||
        !is_finite((float)$landArea) ||
        (float)$landArea < 0.0001 ||
        (float)$landArea > 99999999.9999
    ) {

        $errors["land_area"] = "Invalid land area";

    } else {

        $validated["land_area"] = number_format(
            (float)$landArea,
            4,
            ".",
            ""
        );
    }


    // Land area unit

    $areaUnit = $data["land_area_unit"] ?? null;

    if (
        !in_array(
            $areaUnit,
            ["acre", "hectare"],
            true
        )
    ) {

        $errors["land_area_unit"] = "Invalid area unit";

    } else {

        $validated["land_area_unit"] = $areaUnit;
    }


    // Ownership type

    $ownershipType = $data["ownership_type"] ?? null;

    if (
        !in_array(
            $ownershipType,
            ["owned", "leased", "mixed", "other"],
            true
        )
    ) {

        $errors["ownership_type"] = "Invalid ownership type";

    } else {

        $validated["ownership_type"] = $ownershipType;
    }


    // PIN code

    $pincode = $data["pincode"] ?? null;

    if (
        !is_string($pincode) ||
        !preg_match('/^[1-9][0-9]{5}$/D', $pincode)
    ) {

        $errors["pincode"] = "Invalid PIN code";

    } else {

        $validated["pincode"] = $pincode;
    }


    // GPS coordinates

    $latitude = $data["latitude"] ?? null;

    $longitude = $data["longitude"] ?? null;


    if ($latitude === null && $longitude === null) {

        $validated["latitude"] = null;

        $validated["longitude"] = null;

    } elseif (

        !is_numeric($latitude) ||

        !is_numeric($longitude) ||

        !is_finite((float)$latitude) ||

        !is_finite((float)$longitude) ||

        (float)$latitude < -90 ||

        (float)$latitude > 90 ||

        (float)$longitude < -180 ||

        (float)$longitude > 180

    ) {

        $errors["location"] = "Invalid GPS coordinates";

    } else {

        $validated["latitude"] = (float)$latitude;

        $validated["longitude"] = (float)$longitude;
    }


    if (!empty($errors)) {

        sendResponse(
            false,
            "Invalid farm information",
            ["errors" => $errors],
            422
        );
    }

    return $validated;
}

function createFarm(
    mysqli $conn,
    int $userId,
    array $data
): void {

    $farmerId = getFarmFarmerid(
        $conn,
        $userId
    );

    $farm = validateFarmData($data);

    $query = "INSERT INTO farms (

                  farmer_id,
                  farm_name,
                  description,
                  land_area,
                  land_area_unit,
                  ownership_type,
                  soil_type,
                  irrigation_type,
                  village,
                  district,
                  state,
                  pincode,
                  latitude,
                  longitude

              ) VALUES (

                  ?, ?, ?, ?, ?, ?, ?,
                  ?, ?, ?, ?, ?, ?, ?

              )";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param(
        $stmt,
        "isssssssssssdd",
        $farmerId,

        $farm["farm_name"],

        $farm["description"],

        $farm["land_area"],

        $farm["land_area_unit"],

        $farm["ownership_type"],

        $farm["soil_type"],

        $farm["irrigation_type"],

        $farm["village"],

        $farm["district"],

        $farm["state"],

        $farm["pincode"],

        $farm["latitude"],

        $farm["longitude"]
    );

    mysqli_stmt_execute($stmt);

    $farmId = (int)$conn->insert_id;

    mysqli_stmt_close($stmt);

    sendResponse(
        true,
        "Farm created successfully",
        [
            "farm_id" => $farmId,
            "verification_status" => "draft"
        ],
        201
    );

}

function getFarms(
    mysqli $conn,
    int $userId
): void {

    $farmerId = getFarmFarmerid($conn, $userId);

    $query = "SELECT

                  id,
                  farm_name,
                  description,
                  land_area,
                  land_area_unit,
                  ownership_type,
                  soil_type,
                  irrigation_type,
                  village,
                  district,
                  state,
                  pincode,
                  latitude,
                  longitude,
                  verification_status,
                  is_active,
                  created_at,
                  updated_at

              FROM farms

              WHERE farmer_id = ?

              ORDER BY is_active DESC, id DESC";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "i", $farmerId);

    mysqli_stmt_execute($stmt);

    $result = mysqli_stmt_get_result($stmt);

    $farms = [];

    while($row = mysqli_fetch_assoc($result)){
        $farms[] = $row;
    }

    mysqli_stmt_close($stmt);

    sendResponse(
        true,
        "Farms retrived successfully",

        [
            "total_farms" => count($farms),
            "farms" => $farms
        ],
        200
    );
    
}

function getFarmDetails(
    mysqli $conn,
    int $userId,
    int $farmId
): void {

    $farmerId = getFarmFarmerId(
        $conn,
        $userId
    );

    $farm = getOwnedFarm(
        $conn,
        $farmerId,
        $farmId
    );


    if (!$farm) {

        sendResponse(
            false,
            "Farm not found",
            null,
            404
        );
    }


    unset($farm["reviewed_by"]);


    $query = "SELECT

                  id,
                  farm_id,
                  document_type,
                  original_name,
                  mime_type,
                  file_size,
                  uploaded_at

              FROM farm_documents

              WHERE farm_id = ?

              ORDER BY id DESC";


    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param(
        $stmt,
        "i",
        $farmId
    );

    mysqli_stmt_execute($stmt);

    $result = mysqli_stmt_get_result($stmt);


    $documents = [];

    while ($row = mysqli_fetch_assoc($result)) {

        $documents[] = $row;
    }

    mysqli_stmt_close($stmt);


    sendResponse(

        true,

        "Farm details retrieved successfully",

        [
            "farm" => $farm,
            "documents" => $documents,
            "is_editable" => isFarmEditable($farm)
        ],

        200
    );
}

function updateFarm(
    mysqli $conn,
    int $userId,
    array $data
): void {

    $farmId = requireFarmId($data);

    $farmerId = getFarmFarmerId(
        $conn,
        $userId
    );

    $farm = validateFarmData($data);


    try {

        $conn->begin_transaction();


        $existingFarm = getOwnedFarm(
            $conn,
            $farmerId,
            $farmId,
            true
        );


        if (!$existingFarm) {

            $conn->rollback();

            sendResponse(
                false,
                "Farm not found",
                null,
                404
            );
        }


        if (!isFarmEditable($existingFarm)) {

            $conn->rollback();

            sendResponse(
                false,
                "This farm cannot be edited",
                null,
                409
            );
        }


        $query = "UPDATE farms SET

                      farm_name = ?,
                      description = ?,
                      land_area = ?,
                      land_area_unit = ?,
                      ownership_type = ?,
                      soil_type = ?,
                      irrigation_type = ?,
                      village = ?,
                      district = ?,
                      state = ?,
                      pincode = ?,
                      latitude = ?,
                      longitude = ?

                  WHERE id = ?
                  AND farmer_id = ?";


        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param(

            $stmt,

            str_repeat("s", 11) . "ddii",

            $farm["farm_name"],

            $farm["description"],

            $farm["land_area"],

            $farm["land_area_unit"],

            $farm["ownership_type"],

            $farm["soil_type"],

            $farm["irrigation_type"],

            $farm["village"],

            $farm["district"],

            $farm["state"],

            $farm["pincode"],

            $farm["latitude"],

            $farm["longitude"],

            $farmId,

            $farmerId
        );


        mysqli_stmt_execute($stmt);

        mysqli_stmt_close($stmt);

        $conn->commit();


    } catch (Throwable $e) {

        $conn->rollback();

        error_log(
            "Farm update error: " . $e->getMessage()
        );

        sendResponse(
            false,
            "Unable to update farm",
            null,
            500
        );
    }


    sendResponse(

        true,

        "Farm updated successfully",

        ["farm_id" => $farmId],

        200
    );
}

function uploadFarmDocument(
    mysqli $conn,
    int $userId,
    array $data,
    array $files
) : void {

    $farmId = requireFarmId($data);

    $farmerId = getFarmFarmerid($conn, $userId);

    $documentType = $data["document_type"] ?? null;

    if(!is_string($documentType) || !isset($files["file"]) || !is_array($files["file"])){

        sendResponse(
            false,
            "Document type and file are required",
            null,
            422
        );
    }

    try {

        $document = validateFarmDocument(
            $documentType,
            $files["file"]
        );
    } catch (InvalidArgumentException $e){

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

        $farm = getOwnedFarm(
            $conn,
            $farmerId,
            $farmId,
            true
        );

        if(!$farm){

            $conn->rollback();

            sendResponse(
                false,
                "Farm not found",
                null,
                404
            );
        }

        if(!isFarmEditable($farm)){

            $conn->rollback();

            sendResponse(
                false,
                "Farm documents cannot be modified",
                null,
                409
            );
        }

        $query = "SELECT

                      COUNT(*) AS total_documents,

                      COALESCE(SUM(file_size), 0)
                          AS total_size

                  FROM farm_documents

                  WHERE farm_id = ?";
        
        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param($stmt, "i", $farmId);

        mysqli_stmt_execute($stmt);

        $limits = mysqli_fetch_assoc(
            mysqli_stmt_get_result($stmt)
        );

        mysqli_stmt_close($stmt);

        if(
            (int)$limits["total_documents"] >= MAX_FARM_DOCUMENTS
        ){

            $conn->rollback();

            sendResponse(
                false,
                "maximum document count reached",
                null,
                422
            );
        }

        if(
            (int)$limits["total_size"] + $document["file_size"] > MAX_FARM_TOTAL_SIZE
        ) {
            $conn->rollback();

            sendResponse(
                false,
                "Maximum total storage limit exceeded",
                null,
                422
            );
        }

        $relativePath = storeFarmDocument(
            $farmId,
            $document
        );

        $query = "INSERT INTO farm_documents (

                      farm_id,
                      document_type,
                      original_name,
                      file_path,
                      mime_type,
                      file_size

                  ) VALUES (?, ?, ?, ?, ?, ?)";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param($stmt, "issssi", $farmId, $documentType, $document["original_name"], $relativePath, $document["mime_type"], $document["file_size"] );

        mysqli_stmt_execute($stmt);

        $documentId = (int)$conn->insert_id;

        mysqli_stmt_close($stmt);

        $conn->commit();

    } catch (Throwable $e) {

        $conn->rollback();

        if($relativePath !== null){
            $path = FARM_STORAGE_PATH
                . "/"
                . $relativePath;

            if (is_file($path)) {

                @unlink($path);
            }
        }

         error_log(
            "Farm document upload error: " .
            $e->getMessage()
        );


        sendResponse(
            false,
            "Unable to upload farm document",
            null,
            500
        );
    }

    sendResponse(
        true,
        "Document uploaded successfully",
        [
            "id" => $documentId,

            "farm_id" => $farmId,

            "document_type" => $documentType,

            "original_name" => $document["original_name"],

            "mime_type" => $document["mime_type"],

            "file_size" => $document["file_size"]
        ],
        201
    );
}

function viewFarmDocument(
    mysqli $conn,
    array $user,
    int $documentId
): void {

    if ($user["role"] === "admin") {

        $query = "SELECT *

                  FROM farm_documents

                  WHERE id = ?";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param(
            $stmt,
            "i",
            $documentId
        );

    } elseif ($user["role"] === "farmer") {

        $farmerId = getFarmFarmerId(
            $conn,
            (int)$user["id"]
        );


        $query = "SELECT fd.*

                  FROM farm_documents fd

                  INNER JOIN farms f
                      ON fd.farm_id = f.id

                  WHERE fd.id = ?

                  AND f.farmer_id = ?";


        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param(
            $stmt,
            "ii",
            $documentId,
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


    mysqli_stmt_execute($stmt);

    $document = mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    );

    mysqli_stmt_close($stmt);


    if (!$document) {

        sendResponse(
            false,
            "Document not found",
            null,
            404
        );
    }


    try {

        $filePath = resolveFarmDocumentPath(
            $document["file_path"]
        );

    } catch (RuntimeException $e) {

        sendResponse(
            false,
            "Document file unavailable",
            null,
            404
        );
    }


    $allowedTypes = [
        "image/jpeg",
        "image/png",
        "application/pdf"
    ];

    if (
        !in_array(
            $document["mime_type"],
            $allowedTypes,
            true
        )
    ) {

        sendResponse(
            false,
            "Invalid document format",
            null,
            500
        );
    }


    $handle = @fopen($filePath, "rb");

    if ($handle === false) {

        sendResponse(
            false,
            "Unable to read document",
            null,
            500
        );
    }


    $fileInfo = fstat($handle);

    if ($fileInfo === false) {

        fclose($handle);

        sendResponse(
            false,
            "Unable to read document information",
            null,
            500
        );
    }


    $fileName = preg_replace(

        '/[^a-zA-Z0-9._-]/',

        '_',

        $document["original_name"]
    );


    header(
        "Content-Type: " . $document["mime_type"]
    );

    header(
        "Content-Length: " . $fileInfo["size"]
    );

    header(
        'Content-Disposition: attachment; filename="'
        . $fileName
        . '"'
    );

    header("Cache-Control: private, no-store");

    header("X-Content-Type-Options: nosniff");


    fpassthru($handle);

    fclose($handle);

    exit;
}

function deleteFarmDocument(
    mysqli $conn,
    int $userId,
    array $data
): void {

    $farmerId = getFarmFarmerId(
        $conn,
        $userId
    );


    $documentId = filter_var(

        $data["document_id"] ?? null,

        FILTER_VALIDATE_INT,

        ["options" => ["min_range" => 1]]
    );


    if ($documentId === false) {

        sendResponse(
            false,
            "Invalid document ID",
            null,
            422
        );
    }


    // Identify the farm belonging to the document

    $query = "SELECT fd.farm_id

              FROM farm_documents fd

              INNER JOIN farms f
                  ON fd.farm_id = f.id

              WHERE fd.id = ?

              AND f.farmer_id = ?";


    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param(

        $stmt,

        "ii",

        $documentId,

        $farmerId
    );

    mysqli_stmt_execute($stmt);

    $document = mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    );

    mysqli_stmt_close($stmt);


    if (!$document) {

        sendResponse(
            false,
            "Document not found",
            null,
            404
        );
    }


    $farmId = (int)$document["farm_id"];


    try {

        $conn->begin_transaction();


        $farm = getOwnedFarm(
            $conn,
            $farmerId,
            $farmId,
            true
        );


        if (!$farm || !isFarmEditable($farm)) {

            $conn->rollback();

            sendResponse(
                false,
                "Farm documents cannot be modified",
                null,
                409
            );
        }


        $query = "SELECT file_path

                  FROM farm_documents

                  WHERE id = ?

                  AND farm_id = ?

                  FOR UPDATE";


        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param(

            $stmt,

            "ii",

            $documentId,

            $farmId
        );

        mysqli_stmt_execute($stmt);

        $document = mysqli_fetch_assoc(
            mysqli_stmt_get_result($stmt)
        );

        mysqli_stmt_close($stmt);


        if (!$document) {

            $conn->rollback();

            sendResponse(
                false,
                "Document not found",
                null,
                404
            );
        }


        $query = "DELETE FROM farm_documents

                  WHERE id = ?

                  AND farm_id = ?";


        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param(

            $stmt,

            "ii",

            $documentId,

            $farmId
        );

        mysqli_stmt_execute($stmt);

        mysqli_stmt_close($stmt);

        $conn->commit();


    } catch (Throwable $e) {

        $conn->rollback();

        error_log(
            "Farm document deletion error: " .
            $e->getMessage()
        );

        sendResponse(
            false,
            "Unable to delete document",
            null,
            500
        );
    }


    // Remove physical file after database commit

    try {

        $filePath = resolveFarmDocumentPath(
            $document["file_path"]
        );

        if (!@unlink($filePath)) {

            error_log(
                "Farm document cleanup failed: " .
                $documentId
            );
        }

    } catch (RuntimeException $e) {

        error_log(
            "Farm document file already unavailable"
        );
    }


    sendResponse(

        true,

        "Document deleted successfully",

        null,

        200
    );
}

function validateFarmForSubmission(
    mysqli $conn,
    array $farm
): array {

    $errors = [];

    $farmId = (int)$farm["id"];


    $query = "SELECT document_type, file_path

              FROM farm_documents

              WHERE farm_id = ?";


    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param(
        $stmt,
        "i",
        $farmId
    );

    mysqli_stmt_execute($stmt);

    $result = mysqli_stmt_get_result($stmt);


    $uploadedDocuments = [];


    while ($row = mysqli_fetch_assoc($result)) {

        try {

            resolveFarmDocumentPath(
                $row["file_path"]
            );

            $uploadedDocuments[] =
                $row["document_type"];

        } catch (RuntimeException $e) {

            error_log(
                "Farm document unavailable"
            );
        }
    }

    mysqli_stmt_close($stmt);


    // Farm photograph is mandatory

    if (
        !in_array(
            "farm_photo",
            $uploadedDocuments,
            true
        )
    ) {

        $errors["farm_photo"] =
            "Farm photograph is required";
    }


    // Check land proof

    $hasOwnershipProof = in_array(

        "land_ownership_proof",

        $uploadedDocuments,

        true
    );


    $hasCultivationProof = in_array(

        "cultivation_proof",

        $uploadedDocuments,

        true
    );


    if (!$hasOwnershipProof && !$hasCultivationProof) {

        $errors["land_proof"] =
            "Ownership or cultivation proof is required";
    }


    // Lease agreement

    if (

        in_array(
            $farm["ownership_type"],
            ["leased", "mixed"],
            true
        )

        &&

        !in_array(
            "lease_agreement",
            $uploadedDocuments,
            true
        )

    ) {

        $errors["lease_agreement"] =
            "Lease agreement is required";
    }


    // Mixed land requires ownership proof

    if (

        $farm["ownership_type"] === "mixed"

        &&

        !$hasOwnershipProof

    ) {

        $errors["land_ownership_proof"] =
            "Ownership proof is required for mixed land";
    }


    return $errors;
}

function submitFarm(
    mysqli $conn,
    int $userId,
    array $data
): void {

    $farmId = requireFarmId($data);

    $farmerId = getFarmFarmerId(
        $conn,
        $userId
    );


    try {

        $conn->begin_transaction();


        $farm = getOwnedFarm(

            $conn,

            $farmerId,

            $farmId,

            true
        );


        if (!$farm) {

            $conn->rollback();

            sendResponse(
                false,
                "Farm not found",
                null,
                404
            );
        }


        if (!isFarmEditable($farm)) {

            $conn->rollback();

            sendResponse(
                false,
                "Farm cannot be submitted",
                null,
                409
            );
        }


        $errors = validateFarmForSubmission(
            $conn,
            $farm
        );


        if (!empty($errors)) {

            $conn->rollback();

            sendResponse(

                false,

                "Farm registration is incomplete",

                ["errors" => $errors],

                422
            );
        }


        $query = "UPDATE farms SET

                      verification_status = 'pending',

                      submitted_at = NOW(),

                      reviewed_by = NULL,

                      reviewed_at = NULL,

                      review_remarks = NULL

                  WHERE id = ?

                  AND farmer_id = ?

                  AND is_active = 1

                  AND verification_status IN (
                      'draft',
                      'rejected'
                  )";


        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param(

            $stmt,

            "ii",

            $farmId,

            $farmerId
        );

        mysqli_stmt_execute($stmt);


        if ($stmt->affected_rows !== 1) {

            mysqli_stmt_close($stmt);

            throw new RuntimeException(
                "Farm status update failed"
            );
        }


        mysqli_stmt_close($stmt);

        $conn->commit();


    } catch (Throwable $e) {

        $conn->rollback();

        error_log(
            "Farm submission error: " .
            $e->getMessage()
        );

        sendResponse(
            false,
            "Unable to submit farm",
            null,
            500
        );
    }


    sendResponse(

        true,

        "Farm submitted for verification",

        [

            "farm_id" => $farmId,

            "verification_status" => "pending"
        ],

        200
    );
}

function deactivateFarm(
    mysqli $conn,
    int $userId,
    array $data
): void {

    $farmId = requireFarmId($data);

    $farmerId = getFarmFarmerId(
        $conn,
        $userId
    );


    try {

        $conn->begin_transaction();


        $farm = getOwnedFarm(

            $conn,

            $farmerId,

            $farmId,

            true
        );


        if (!$farm) {

            $conn->rollback();

            sendResponse(
                false,
                "Farm not found",
                null,
                404
            );
        }


        if (!isFarmEditable($farm)) {

            $conn->rollback();

            sendResponse(
                false,
                "Only active draft or rejected farms can be deactivated",
                null,
                409
            );
        }


        $query = "UPDATE farms

                  SET is_active = 0

                  WHERE id = ?

                  AND farmer_id = ?

                  AND is_active = 1";


        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param(

            $stmt,

            "ii",

            $farmId,

            $farmerId
        );

        mysqli_stmt_execute($stmt);

        mysqli_stmt_close($stmt);

        $conn->commit();


    } catch (Throwable $e) {

        $conn->rollback();

        error_log(
            "Farm deactivation error: " .
            $e->getMessage()
        );

        sendResponse(
            false,
            "Unable to deactivate farm",
            null,
            500
        );
    }


    sendResponse(

        true,

        "Farm deactivated successfully",

        ["farm_id" => $farmId],

        200
    );
}