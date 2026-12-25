<?php

require_once __DIR__ . "/../config/config.php";

function getDocumentRules(string $documentType): array {

    // Supported image formats

    $imageTypes = [
        "image/jpeg" => "jpg",
        "image/png"  => "png"
    ];

    // Supported document formats

    $documentTypes = [
        "image/jpeg"      => "jpg",
        "image/png"       => "png",
        "application/pdf" => "pdf"
    ];

    $rules = [

        "profile_photo" => [
            "mime_types" => $imageTypes,
            "max_size" => MAX_IMAGE_SIZE
        ],

        "identity_proof" => [
            "mime_types" => $documentTypes,
            "max_size" => MAX_IMAGE_SIZE
        ],

        "field_photo" => [
            "mime_types" => $imageTypes,
            "max_size" => MAX_IMAGE_SIZE
        ]
    ];

    $otherTypes = [
        "land_ownership_proof",
        "cultivation_proof",
        "lease_agreement",
        "farmer_certificate",
        "other"
    ];

    foreach ($otherTypes as $type) {

        $rules[$type] = [
            "mime_types" => $documentTypes,
            "max_size" => MAX_DOCUMENT_SIZE
        ];
    }

    if (!isset($rules[$documentType])) {

        throw new InvalidArgumentException(
            "Invalid document type"
        );
    }

    return $rules[$documentType];
}
function validateUploadedDocument(
    array $file,
    String $doucmentType
): array {

    $rules = getDocumentRules($doucmentType);

    if(!isset (
        $file["error"],
        $file["tmp_name"],
        $file["name"]
    ) || 
        !is_int($file["error"])||
        !is_string($file["tmp_name"]) ||
        !is_string($file["name"])
    ){

        throw new InvalidArgumentException(
            "Invalid file upload"
        );
    }

    if($file["error"] !== UPLOAD_ERR_OK){

        throw new InvalidArgumentException(
            "File upload failed"
        );
    }

    $tempPath = $file["tmp_name"];

    if(!is_uploaded_file($tempPath)){

        throw new InvalidArgumentException(
            "Invalid uploaded file"
        );
    }

    $fileSize = filesize($tempPath);

    if (
        $fileSize === false ||
        $fileSize <= 0 ||
        $fileSize > $rules["max_size"]
    ) {

        throw new InvalidArgumentException(
            "Invalid file size or file size exceeds limit"
        );
    }


    $finfo = new finfo(FILEINFO_MIME_TYPE);

    $mimeType = $finfo->file($tempPath);

    if (
        !$mimeType ||
        !isset($rules["mime_types"][$mimeType])
    ) {

        throw new InvalidArgumentException(
            "Unsupported file format"
        );
    }

    if (str_starts_with($mimeType, "image/")) {

        $imageInfo = @getimagesize($tempPath);

        if (
            !$imageInfo ||
            $imageInfo["mime"] !== $mimeType ||
            $imageInfo[0] > 10000 ||
            $imageInfo[1] > 10000
        ) {

            throw new InvalidArgumentException(
                "Invalid image or image dimensions"
            );
        }
    }

    $originalName = basename(
        str_replace("\\", "/", $file["name"])
    );

    $originalName = preg_replace(
        '/[^a-zA-Z0-9._ -]/',
        "_",
        $originalName
    );

    $originalName = substr($originalName, 0, 200);

    if (empty($originalName)) {
        $originalName = "document";
    }

    return [
        "original_name" => $originalName,
        "temp_path" => $tempPath,
        "mime_type" => $mimeType,
        "file_size" => $fileSize,
        "extension" => $rules["mime_types"][$mimeType]
    ];
}

function storeVerificationDocument(
    array $document,
    int $applicationId
): string{

    $directory = VERIFICATION_STORAGE_PATH. "/". $applicationId;

    if(!is_dir($directory) && !mkdir($directory, 0750, true) && !is_dir($directory)){

        throw new RuntimeException(
            "unable to create storage directory"
        );
    }

    $fileName = bin2hex(random_bytes(32)) . "." . $document["extension"];

    $relativePath = $applicationId . "/" . $fileName;

    $destination = VERIFICATION_STORAGE_PATH . "/" . $relativePath;

    if(!move_uploaded_file(
        $document["temp_path"],
        $destination
    )){

        throw new RuntimeException(
            "unable to store document"
        );
    }

    return $relativePath;
}

function resolveVerificationDocumentPath(
    string $relativePath
): string{


     if (!preg_match(
        '~^[1-9][0-9]*/[a-f0-9]{64}\.(jpg|png|pdf)$~D',
        $relativePath
    )) {

        throw new RuntimeException(
            "Invalid document path"
        );
    }

    $basePath = realpath(VERIFICATION_STORAGE_PATH);

    $filePath = realpath(
        VERIFICATION_STORAGE_PATH . "/" . $relativePath
    );

    if (
        $basePath === false ||
        $filePath === false ||
        !str_starts_with(
            $filePath,
            $basePath . DIRECTORY_SEPARATOR
        ) ||
        !is_file($filePath)
    ) {

        throw new RuntimeException(
            "Document file not found"
        );
    }

    return $filePath;
}
