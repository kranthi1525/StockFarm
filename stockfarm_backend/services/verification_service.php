<?php

require_once __DIR__ . "/../helpers/response.php";
require_once __DIR__ . "/../helpers/validation.php";
require_once __DIR__ . "/../helpers/upload.php";


function getFarmerProfileRecord(
    mysqli $conn,
    int $userId
): array {

    $query = "SELECT id, user_id, verification_status FROM farmer_profiles WHERE user_id = ? LIMIT 1";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "i", $userId);

    mysqli_stmt_execute($stmt);

    $result = mysqli_stmt_get_result($stmt);

    $profile = mysqli_fetch_assoc($result);

    mysqli_stmt_close($stmt);

    if(!$profile){
        sendResponse(
            false,
            "Farmer profile not found",
            null,
            404,
        );
    }
    return $profile;
}

function getOwnedApplication(
    mysqli $conn,
    int $farmerId,
    int $applicationId
): array {
    
    $query = "SELECT * FROM farmer_verifications WHERE id = ? AND farmer_id = ? LIMIT 1";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "ii", $applicationId, $farmerId);

    mysqli_stmt_execute($stmt);

    $result = mysqli_stmt_get_result($stmt);

    $application = mysqli_fetch_assoc($result);

    if(!$application){
        sendResponse(
            false,
            "verification application not found",
            null,
            404,
        );
    }

    return $application;
}

function createVerificationApplication(
    mysqli $conn,
    array $user
): void {

    $profile = getFarmerProfileRecord(
        $conn,
        (int)$user["id"]
    );
    
    $farmerId = (int)$profile["id"];

    if($profile["verification_status"] === "verified"){

        sendResponse(
            false,
            "Farmer is already verified.",
            null,
            409
        );
    }

    $query = "SELECT id, status FROM farmer_verifications WHERE farmer_id = ? AND status IN ('draft', 'pending') LIMIT 1";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "i", $farmerId);

    mysqli_stmt_execute($stmt);

    $result = mysqli_stmt_get_result($stmt);

    $existing = mysqli_fetch_assoc($result);

    mysqli_stmt_close($stmt);

    if($existing){
        sendResponse(
            true,
            "Existing application retrived",
            $existing
        );
    }

    try{

        $query = "INSERT INTO farmer_verifications (farmer_id, full_name) VALUES (?, ?)";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param($stmt, "is", $farmerId, $user["full_name"]);

        mysqli_stmt_execute($stmt);

        $applicationId = mysqli_insert_id($conn);
        
        mysqli_stmt_close($stmt);

    } catch (mysqli_sql_exception $e) {

        if($e->getCode() === 1062){
            sendResponse(
                false,
                "An open application already exists. Please retry.",
                null,
                409
            );
        }

        error_log($e->getMessage());

        sendResponse(
            false,
            "Unable to create application",
            null,
            500
        );

    }

    sendResponse(
        true,
        "Verification application created",
        [
            "id" => $applicationId,
            "status" => "draft"
        ],
        201
    );
}

function getVerificationApplication(
    mysqli $conn,
    int $userID
): void {

    $profile = getFarmerProfileRecord(
        $conn,
        $userID
    );

    $farmerId = (int)$profile["id"];

    $query = "SELECT * FROM farmer_verifications WHERE farmer_id = ? ORDER BY id DESC limit 1";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "i", $farmerId);

    mysqli_stmt_execute($stmt);

    $result = mysqli_stmt_get_result($stmt);

    $application = mysqli_fetch_assoc($result);

    mysqli_stmt_close($stmt);

    $dcuments = [];

    if($application){

        $applicationId = (int)$application["id"];

        unset($application["open_farmer_id"]);
        unset($application["reviewed_by"]);


        $query = "SELECT 
                        id,
                        document_type,
                        original_name,
                        mime_type,
                        file_size,
                        uploaded_at
                    FROM verification_documents WHERE verification_id = ? ORDER BY id ASC";

        $stmt = mysqli_prepare($conn, $query);
        
        mysqli_stmt_bind_param($stmt, "i", $applicationId);

        mysqli_stmt_execute($stmt);

        $result = mysqli_stmt_get_result($stmt);

        while($row = mysqli_fetch_assoc($result)){
            $dcuments[] = $row;
        }

        mysqli_stmt_close($stmt);
    }

    sendResponse(
        true,
        "verification information retrived",
        [
            "verification_status" => $profile["verification_status"],
            
            "application" => $application,

            "documents" => $dcuments
        ]
    );
}



function validateVerificationSection(
    string $section,
    array $data
): array {

    switch ($section) {

        case "personal":

            $rules = [
                "full_name" => [2, 100],
                "residential_address" => [5, 1000],
                "village" => [2, 100],
                "district" => [2, 100],
                "state" => [2, 100]
            ];

            $values = [];

            foreach ($rules as $field => $limits) {

                $value = $data[$field] ?? null;

                if (!isValidText(
                    $value,
                    $limits[0],
                    $limits[1]
                )) {
                    sendResponse(
                        false,
                        "Invalid " . $field,
                        null,
                        422
                    );
                }

                $values[$field] = trim($value);
            }

            if (!isValidPincode($data["pincode"] ?? null)) {
                sendResponse(false, "Invalid PIN code", null, 422);
            }

            if (!isAllowedValue(
                $data["identity_proof_type"] ?? null,
                ["voter_id", "driving_license", "passport", "other"]
            )) {
                sendResponse(false, "Invalid identity proof type", null, 422);
            }

            $values["pincode"] = $data["pincode"];
            $values["identity_proof_type"] = $data["identity_proof_type"];

            return $values;


        case "farming":

            $experience = $data["farming_experience"] ?? null;

            if (
                !is_int($experience) ||
                $experience < 0 ||
                $experience > 100
            ) {
                sendResponse(false, "Invalid farming experience", null, 422);
            }

            $enumRules = [
                "farming_occupation" => [
                    "full_time", "part_time"
                ],
                "farmer_category" => [
                    "owner", "tenant", "leaseholder", "other"
                ],
                "farming_practice" => [
                    "conventional", "organic", "mixed"
                ]
            ];

            $values = [
                "farming_experience" => $experience
            ];

            foreach ($enumRules as $field => $allowed) {

                $value = $data[$field] ?? null;

                if (!isAllowedValue($value, $allowed)) {
                    sendResponse(false, "Invalid " . $field, null, 422);
                }

                $values[$field] = $value;
            }

            if (!isValidText($data["major_crops"] ?? null, 2, 500)) {
                sendResponse(false, "Invalid major crops", null, 422);
            }

            if (!isValidText($data["farming_description"] ?? null, 5, 2000)) {
                sendResponse(false, "Invalid farming description", null, 422);
            }

            $values["major_crops"] = trim($data["major_crops"]);
            $values["farming_description"] = trim($data["farming_description"]);

            return $values;


        case "land":

            $fields = $data["number_of_fields"] ?? null;
            $area = $data["total_land_area"] ?? null;

            if (!is_int($fields) || $fields < 1 || $fields > 10000) {
                sendResponse(false, "Invalid number of fields", null, 422);
            }

            if (
                (!is_int($area) && !is_float($area)) ||
                !is_finite((float)$area) ||
                $area < 0.0001 ||
                $area > 99999999.9999
            ) {
                sendResponse(false, "Invalid land area", null, 422);
            }

            if (!isAllowedValue(
                $data["land_area_unit"] ?? null,
                ["acre", "hectare"]
            )) {
                sendResponse(false, "Invalid land area unit", null, 422);
            }

            if (!isAllowedValue(
                $data["land_ownership_type"] ?? null,
                ["owned", "leased", "mixed", "other"]
            )) {
                sendResponse(false, "Invalid land ownership type", null, 422);
            }

            $values = [
                "number_of_fields" => $fields,
                "total_land_area" => number_format($area, 4, ".", ""),
                "land_area_unit" => $data["land_area_unit"],
                "land_ownership_type" => $data["land_ownership_type"]
            ];

            foreach (
                ["land_village", "land_district", "land_state"]
                as $field
            ) {

                if (!isValidText($data[$field] ?? null, 2, 100)) {
                    sendResponse(false, "Invalid " . $field, null, 422);
                }

                $values[$field] = trim($data[$field]);
            }

            $latitude = $data["latitude"] ?? null;
            $longitude = $data["longitude"] ?? null;

            if (($latitude === null) !== ($longitude === null)) {
                sendResponse(false, "Provide both coordinates", null, 422);
            }

            if ($latitude !== null) {

                if (
                    !is_numeric($latitude) ||
                    !is_numeric($longitude) ||
                    $latitude < -90 ||
                    $latitude > 90 ||
                    $longitude < -180 ||
                    $longitude > 180
                ) {
                    sendResponse(false, "Invalid GPS coordinates", null, 422);
                }
            }

            $values["latitude"] = $latitude;
            $values["longitude"] = $longitude;

            return $values;


        default:

            sendResponse(
                false,
                "Invalid application section",
                null,
                422
            );
            exit;
    }
}


function saveVerificationApplication(
    mysqli $conn,
    int $userId,
    array $data
): void {

    $applicationId = $data["application_id"] ?? null;
    $section = $data["section"] ?? null;
    $sectionData = $data["data"] ?? null;

    if (
        !is_int($applicationId) ||
        $applicationId < 1 ||
        !is_string($section) ||
        !is_array($sectionData)
    ) {
        sendResponse(
            false,
            "Invalid application request",
            null,
            422
        );
    }

    $profile = getFarmerProfileRecord(
        $conn,
        $userId
    );

    $farmerId = (int)$profile["id"];

    $application = getOwnedApplication(
        $conn,
        $farmerId,
        $applicationId
    );

    if ($application["status"] !== "draft") {
        sendResponse(
            false,
            "Only draft applications can be edited",
            null,
            409
        );
    }

    $values = validateVerificationSection(
        $section,
        $sectionData
    );

    $columns = [];
    $parameters = [];
    $types = "";

    foreach ($values as $column => $value) {

        $columns[] = $column . " = ?";

        $parameters[] = $value;

        $types .= is_int($value) ? "i" : "s";
    }

    $parameters[] = $applicationId;
    $parameters[] = $farmerId;

    $types .= "ii";

    $query = "UPDATE farmer_verifications SET "
        . implode(", ", $columns)
        . " WHERE id = ?
            AND farmer_id = ?
            AND status = 'draft'";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param(
        $stmt,
        $types,
        ...$parameters
    );

    mysqli_stmt_execute($stmt);

    $affected = mysqli_stmt_affected_rows($stmt);

    mysqli_stmt_close($stmt);

    if ($affected === 0) {

        $current = getOwnedApplication(
            $conn,
            $farmerId,
            $applicationId
        );

        if ($current["status"] !== "draft") {
            sendResponse(
                false,
                "Application is no longer editable",
                null,
                409
            );
        }
    }

    sendResponse(
        true,
        "Application section saved successfully",
        [
            "application_id" => $applicationId,
            "section" => $section
        ]
    );
}


function lockVerificationApplication(
    mysqli $conn,
    int $userId,
    int $applicationId
): ?array {

    $query ="SELECT id, verification_status FROM farmer_profiles WHERE user_id = ? FOR UPDATE";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "i", $userId);

    mysqli_stmt_execute($stmt);

    $result = mysqli_stmt_get_result($stmt);

    $profile = mysqli_fetch_assoc($result);

    mysqli_stmt_close($stmt);

    if(!$profile){
        return null;
    }

    $farmerId = (int)$profile["id"];

    $query = "SELECT id, farmer_id, status FROM farmer_verifications where id = ? AND farmer_id = ? FOR UPDATE";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param(
        $stmt, "ii", $applicationId, $farmerId
    );

    mysqli_stmt_execute($stmt);

    $application = mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    );

    mysqli_stmt_close($stmt);

    return $application ?: null;
}

function uploadVerificationDocument(
    mysqli $conn,
    int $userId,
    array $data,
    array $files
): void {

    $applicationId = filter_var(
        $data["application_id"] ?? null,
        FILTER_VALIDATE_INT,
        ["options" => ["min_range" => 1]]
    );

    $documentType = $data["document_type"] ?? null;

    if(
        !$applicationId || !is_string($documentType) || !isset($files["file"]) || !is_array($files["file"])
    ){
        sendResponse(
            false,
            "Missing or invalid upload fields",
            null,
            422
        );
    }

    try {

        $document = validateUploadedDocument(
            $files["file"],
            $documentType
        );
    } catch (InvalidArgumentException $e){

        sendResponse(
            false,
            $e -> getMessage(),
            null,
            422
        );
    }

    $relativePath = null;

    try {

            $conn->begin_transaction();

            $application = lockVerificationApplication(
                $conn,
                $userId,
                $applicationId
            );

            if(!$application){

                $conn->rollback();

                sendResponse(
                    false,
                    "Application not fount",
                    null,
                    404
                );
            }

            if($application["status"] !== "draft"){

                $conn->rollback();

                sendResponse(
                    false,
                    "Only draft applications can be modified",
                    null,
                    409
                );
            }

            $query = "SELECT COUNT(*) AS total_documents, COALESCE(SUM(file_size), 0) AS total_size FROM verification_documents WHERE verification_id = ?";

            $stmt = mysqli_prepare($conn, $query);

            mysqli_stmt_bind_param($stmt, "i", $applicationId);

            mysqli_stmt_execute($stmt);

            $usage = mysqli_fetch_assoc(
                mysqli_stmt_get_result($stmt)
            );

            mysqli_stmt_close($stmt);

            if(
                (int) $usage["total_documents"] >= MAX_VERIFICATION_DOCUMENTS || (int) $usage["total_size"] + $document["file_size"] > MAX_VERIFICATION_TOTAL_SIZE
            ){

                $conn->rollback();

                sendResponse(
                    false,
                    "Application document limit exceeded",
                    null,
                    422
                );
            }

            $relativePath = storeVerificationDocument(
                $document,
                $applicationId
            );

            $query = "INSERT INTO verification_documents 
                        (
                            verification_id,
                            document_type,
                            original_name,
                            file_path,
                            mime_type,
                            file_size                       
                         ) 
                         VALUES (?, ?, ?, ?, ?, ?)
                         ";

            $stmt = mysqli_prepare($conn, $query);

            mysqli_stmt_bind_param(
                $stmt,
                "issssi",
                $applicationId,
                $documentType,
                $document["original_name"],
                $relativePath,
                $document["mime_type"],
                $document["file_size"]
            );

            mysqli_stmt_execute($stmt);

            $documentId = $conn->insert_id;

            mysqli_stmt_close($stmt);

            $conn->commit();
    } catch (Throwable $e){

        $conn->rollback();
        if($relativePath !== null){
            $path = VERIFICATION_STORAGE_PATH . "/". $relativePath;
            if(is_file($path) && !@unlink($path)){
                error_log("upload cleanup failed");
            }
        }
         error_log($e->getMessage());

        sendResponse(
            false,
            "Document upload failed",
            null,
            500
        );

    }
    sendResponse(
        true,
        "Document uploaded sucecssfully",
        [
            "id" => $documentId,
            "verification_id" => $applicationId,
            "document_type" => $documentType,
            "original_name" => $document["original_name"],
            "mime_type" => $document["mime_type"],
            "file_size" => $document["file_size"]
        ],
        201
    );
    
    
}

function viewVerificationDocument(
    mysqli $conn,
    array $user,
    int $documentId
): void {

    $userId = (int) $user["id"];

    if($user["role"] === "admin") {

        $query = "SELECT d.* FROM verification_documents d WHERE d.id = ? LIMIT 1";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param($stmt, "i", $documentId);

    } elseif ( $user["role"] === "farmer"){

        $query = "SELECT d.* FROM verification_documents d INNER JOIN farmer_verifications v ON d.verification_id = v.id INNER JOIN farmer_profiles f ON v.farmer_id = f.id WHERE d.id = ? AND f.user_id = ? LIMIT 1";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param($stmt, "ii", $documentId, $userId);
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

    if(!$document){

        sendResponse(
            false,
            "document not found",
            null,
            404
        );
    }

    try {

        $filePath = resolveVerificationDocumentPath(
            $document["file_path"]
        );
    } catch (RuntimeException $e){

        error_log($e->getMessage());

        sendResponse(
            false,
            "Document file unavialable",
            null,
            404
        );
    }
}

function deleteVerificationDocument(
    mysqli $conn,
    int $userId,
    array $data
): void {

    $documentId = $data["document_id"] ?? null;

    if(!is_int($documentId) || $documentId < 1){

            sendResponse(
                false,
                "Invalid document ID",
                null,
                422
            );
    }

    $query = "SELECT d.verification_id 
                FROM verification_documents d 
                INNER JOIN farmer_verifications v 
                ON d.verification_id = v.id
                INNER JOIN farmer_profiles f 
                ON v.farmer_id = f.id
                WHERE d.id = ? AND f.user_id = ? LIMIT 1";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "ii", $documentId, $userId);

    mysqli_stmt_execute($stmt);

    $record = mysqli_fetch_assoc(
        mysqli_stmt_get_result($stmt)
    );

    mysqli_stmt_close($stmt);

    if(!$record){

            sendResponse(
                false,
                "Document not found",
                null,
                404
            );
    }

    $applicationId = (int)$record["verification_id"];

    try{

        $conn->begin_transaction();

        $application = lockVerificationApplication(
            $conn,
            $userId,
            $applicationId
        );

        if(!$application){
            $conn->rollback();

            sendResponse(
                false,
                "Application not found",
                null,
                404
            );
        }

        if($application["status"] != "draft"){

            $conn->rollback();

            sendResponse(
                false,
                "Only draft applications can be modified",
                null,
                409
            );
        }

        $query = "SELECT file_path FROM verification_documents WHERE id = ? AND verification_id = ? FOR UPDATE";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param($stmt, "ii", $documentId, $applicationId);

        mysqli_stmt_execute($stmt);

        $document = mysqli_fetch_assoc(
            mysqli_stmt_get_result($stmt)
        );

        mysqli_stmt_close($stmt);

        if(!$document){

            $conn->rollback();

            sendResponse(
                false,
                "Document not found",
                null,
                404
            );
        }

        $query = "DELETE FROM verification_documents WHERE id = ? AND verification_id = ?";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param($stmt, "ii", $documentId, $applicationId);

        mysqli_stmt_execute($stmt);

        mysqli_stmt_close($stmt);

        $conn->commit();

    } catch (Throwable $e){

        $conn->rollback();

        error_log($e->getMessage());

        sendResponse(
            false,
            "Document deletion failed",
            null,
            500
        );

    } 

    try {

        $filePath = resolveVerificationDocumentPath(
            $document["file_path"]
        );

        if (!@unlink($filePath)) {

            error_log(
                "Document cleanup failed for ID: "
                . $documentId
            );
        }

    } catch (RuntimeException $e) {

        error_log($e->getMessage());
    }

    sendResponse(
        true,
        "Document deleted successfully"
    );
}


function validateApplicationForSubmission(
    mysqli $conn,
    array $application
): array {

    $errors = [];

    $requiredFields = [

        // Personal information
        "full_name",
        "residential_address",
        "village",
        "district",
        "state",
        "pincode",
        "identity_proof_type",

        // Agricultural information
        "farming_experience",
        "farming_occupation",
        "farmer_category",
        "major_crops",
        "farming_practice",
        "farming_description",

        // Land information
        "number_of_fields",
        "total_land_area",
        "land_area_unit",
        "land_ownership_type",
        "land_village",
        "land_district",
        "land_state"
    ];

    foreach ($requiredFields as $field){

        $value = $application[$field] ?? null;

        if( $value === null || (is_string($value)) && trim($value) === ""){

            $errors[$field] = "This field is required";
        }
    }

    if((int)($application["number_of_fields"] ?? 0) < 1){

        $errors["number_of_fields"] = "At least one field is required";
    }

    if(
        (float) ($application["total_land_area"] ?? 0) <= 0
    ){
        $errors["total_land_area"] = "Land are must be greater than zero";
    }

    $applicationId = (int)$application["id"];

    $query = "SELECT document_type, file_path FROM verification_documents WHERE verification_id = ?";

    $stmt = mysqli_prepare($conn, $query);

    mysqli_stmt_bind_param($stmt, "i", $applicationId);

    mysqli_stmt_execute($stmt);

    $result = mysqli_stmt_get_result($stmt);

    $uploadedDocuments = [];

    while ($row = mysqli_fetch_assoc($result)){

        try{

            resolveVerificationDocumentPath(
                $row["file_path"]
            );
            $uploadedDocuments[] = $row["document_type"];

        } catch (RuntimeException $e){

            error_log(
                "verification document unavailable"
            );
        }
    }

    mysqli_stmt_close($stmt);

    $requriedDocuments = [
        "profile_photo",
        "identity_proof",
        "field_photo"
    ];

    foreach($requriedDocuments as $documentType){

        if(!in_array($documentType, $uploadedDocuments, true)){
            $errors[$documentType] = "Required documnet is missing";
        }
    }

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

    if(!$hasOwnershipProof && !$hasCultivationProof){
        $errors["land_proof"] = "Land ownership or cultivation proof is required";
    }

    $ownershipType = $application["land_ownership_type"] ?? null;

    $farmerCategory = $application["farmer_category"] ?? null;

    $requiresLeaseAgreement =

        in_array(
            $ownershipType,
            ["leased", "mixed"],
            true
        ) ||

        in_array(
            $farmerCategory,
            ["tenant", "leaseholder"],
            true
        );

    if (
        $requiresLeaseAgreement &&
        !in_array(
            "lease_agreement",
            $uploadedDocuments,
            true
        )
    ) {

        $errors["lease_agreement"] =
            "Lease agreement is required";
    }

    if (
        $ownershipType === "mixed" &&
        !$hasOwnershipProof
    ) {

        $errors["land_ownership_proof"] =
            "Ownership proof is required for mixed land";
    }

    return $errors;
}

function submitVerificationApplication(
    mysqli $conn,
    int $userId,
    array $data
): void {

    $applicationId = $data["application_id"] ?? null;

    $declarationAccepted =
        $data["declaration_accepted"] ?? null;

    $declarationVersion =
        $data["declaration_version"] ?? null;


    // Validate application ID

    if (
        !is_int($applicationId) ||
        $applicationId < 1
    ) {

        sendResponse(
            false,
            "Invalid application ID",
            null,
            422
        );
    }


    // Validate declaration acceptance

    if ($declarationAccepted !== true) {

        sendResponse(
            false,
            "Declaration must be accepted",
            null,
            422
        );
    }


    // Validate declaration version

    if (
        $declarationVersion !==
        VERIFICATION_DECLARATION_VERSION
    ) {

        sendResponse(
            false,
            "Invalid or outdated declaration version",
            null,
            422
        );
    }


    try {

        $conn->begin_transaction();


        // Lock application and verify ownership

        $application = lockVerificationApplication(
            $conn,
            $userId,
            $applicationId
        );

        if (!$application) {

            $conn->rollback();

            sendResponse(
                false,
                "Application not found",
                null,
                404
            );
        }


        // Only draft applications can be submitted

        if ($application["status"] !== "draft") {

            $conn->rollback();

            sendResponse(
                false,
                "Only draft applications can be submitted",
                null,
                409
            );
        }


        $farmerId = (int) $application["farmer_id"];


        // Check farmer verification status

        $query = "SELECT verification_status
                  FROM farmer_profiles
                  WHERE id = ?
                  FOR UPDATE";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param(
            $stmt,
            "i",
            $farmerId
        );

        mysqli_stmt_execute($stmt);

        $profile = mysqli_fetch_assoc(
            mysqli_stmt_get_result($stmt)
        );

        mysqli_stmt_close($stmt);


        if (
            !$profile ||
            !in_array(
                $profile["verification_status"],
                ["unverified", "rejected"],
                true
            )
        ) {

            $conn->rollback();

            sendResponse(
                false,
                "Farmer cannot submit another application",
                null,
                409
            );
        }


        // Retrieve complete application details

        error_log("========== SUBMISSION DEBUG ==========");

        error_log("Authenticated User ID: " . $userId);

        error_log("Requested Application ID: " . $applicationId);

        error_log(
            "Declaration Accepted: " .
            json_encode($declarationAccepted)
        );

        error_log("Declaration Version: " . $declarationVersion);

        $query = "SELECT *
                  FROM farmer_verifications
                  WHERE id = ?
                  AND farmer_id = ?
                  AND status = 'draft'
                  FOR UPDATE";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param(
            $stmt,
            "ii",
            $applicationId,
            $farmerId
        );

        mysqli_stmt_execute($stmt);

        $application = mysqli_fetch_assoc(
            mysqli_stmt_get_result($stmt)
        );

        mysqli_stmt_close($stmt);


        if (!$application) {

            $conn->rollback();

            sendResponse(
                false,
                "Application not found or no longer editable",
                null,
                409
            );
        }


        // Temporary debugging

        error_log(
            "Application keys: " .
            json_encode(array_keys($application))
        );

        error_log(
            "Full name available: " .
            (isset($application["full_name"]) ? "YES" : "NO")
        );

        error_log(
            "Farming experience available: " .
            (isset($application["farming_experience"]) ? "YES" : "NO")
        );

        error_log(
            "Land area available: " .
            (isset($application["total_land_area"]) ? "YES" : "NO")
        );


        // Validate all information and documents

        $errors = validateApplicationForSubmission(
            $conn,
            $application
        );


        if (!empty($errors)) {

            error_log(
                "Submission validation errors: " .
                json_encode($errors)
            );

            $conn->rollback();

            sendResponse(
                false,
                "Application is incomplete",
                ["errors" => $errors],
                422
            );
        }


        // Update verification application

        $query = "UPDATE farmer_verifications
                  SET
                      status = 'pending',
                      declaration_accepted = 1,
                      declaration_version = ?,
                      declaration_accepted_at = NOW(),
                      submitted_at = NOW()
                  WHERE id = ?
                  AND farmer_id = ?
                  AND status = 'draft'";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param(
            $stmt,
            "sii",
            $declarationVersion,
            $applicationId,
            $farmerId
        );

        mysqli_stmt_execute($stmt);


        if ($stmt->affected_rows !== 1) {

            mysqli_stmt_close($stmt);

            throw new RuntimeException(
                "Application status update failed"
            );
        }

        mysqli_stmt_close($stmt);


        // Update farmer profile verification status

        $query = "UPDATE farmer_profiles
                  SET verification_status = 'pending',
                      verified_at = NULL
                  WHERE id = ?
                  AND verification_status IN (
                      'unverified',
                      'rejected'
                  )";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param(
            $stmt,
            "i",
            $farmerId
        );

        mysqli_stmt_execute($stmt);


        if ($stmt->affected_rows !== 1) {

            mysqli_stmt_close($stmt);

            throw new RuntimeException(
                "Farmer profile update failed"
            );
        }

        mysqli_stmt_close($stmt);


        // Commit both status updates

        $conn->commit();


    } catch (Throwable $e) {

        $conn->rollback();

        error_log(
            "Application submission error: " .
            $e->getMessage()
        );

        sendResponse(
            false,
            "Application submission failed",
            null,
            500
        );
    }


    // Return successful response

    sendResponse(
        true,
        "Application submitted successfully",
        [
            "application_id" => $applicationId,
            "status" => "pending",
            "verification_status" => "pending"
        ],
        200
    );
}