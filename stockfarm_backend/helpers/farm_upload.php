<?php

require_once __DIR__ .'/../config/config.php';

function validateFarmDocument(
    string $documentType,
    array $file
): array {

    $imageTypes = [
        "image/jpeg" => "jpg",
        "image/png" => "png"
    ];

    $documentTypes = [
        "image/jpeg" => "jpg",
        "image/png" => "png",
        "application/pdf" => "pdf"
    ];

    $rules = [

        "farm_photo" => [
            "types" => $imageTypes,
            "max_size" => MAX_IMAGE_SIZE
        ],

        "land_ownership_proof" => [
            "types" => $documentTypes,
            "max_size" => MAX_DOCUMENT_SIZE
        ],

        "cultivation_proof" => [
            "types" => $documentTypes,
            "max_size" => MAX_DOCUMENT_SIZE
        ],

        "lease_agreement" => [
            "types" => $documentTypes,
            "max_size" => MAX_DOCUMENT_SIZE
        ],

        "other" => [
            "types" => $documentTypes,
            "max_size" => MAX_DOCUMENT_SIZE
        ]
    ];

    if(!isset($rules[$documentType])) {

        throw new InvalidArgumentException(
            "Invalid document type"
        );
    }

    $rule = $rules[$documentType];
    
    if(
        ($file["error"] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK
    ) {

        throw new InvalidArgumentException(
            "File upload failed"
        );
    }

    $tempPath = $file["tmp_name"] ?? null;

    if(!is_string($tempPath) || !is_uploaded_file($tempPath)){

        throw new InvalidArgumentException(
            "Invalid uploaded file"
        );
    }

    $fileSize = filesize($tempPath);

    if( $fileSize === false || $fileSize <= 0 || $fileSize > $rule["max_size"]){

        throw new InvalidArgumentException(
            "Invalid file size or file size limit exceeded"
        );
    }

    // detect actual file mime type 

    $finfo = new finfo(FILEINFO_MIME_TYPE);

    $mimeType = $finfo->file($tempPath);

    if($mimeType === false || !isset($rule["types"][$mimeType])){

        throw new InvalidArgumentException(
            "Unsupported file format"
        );
    }

    // additional image validation 

    if(str_starts_with($mimeType, "image/")){
        $imageInfo = @getimagesize($tempPath);

        if($imageInfo === false || $imageInfo["mime"] !== $mimeType || $imageInfo[0] > 10000 || $imageInfo[1] > 10000){

            throw new InvalidArgumentException(
                "Invalid image file"
            );
        }
    }

    $originalName = basename(
        str_replace(
            "\\",
            "/",
            $file["name"] ?? "document"
        )
    );

    $originalName = preg_replace(
        '/[^a-zA-Z0-9._-]/',
        '_',
        $originalName
    );

    $originalName = substr(
        $originalName ?: "document",
        0,
        200
    );
    
    return [

        "original_name" => $originalName,

        "temp_path" => $tempPath,

        "mime_type" => $mimeType,

        "file_size" => $fileSize,

        "extension" => $rule["types"][$mimeType]
    ];
}

function storeFarmDocument(
    int $farmId,
    array $document 
): string {

    $directory = FARM_STORAGE_PATH . "/" . $farmId;

    if(!is_dir($directory)){

         if (
            !mkdir($directory, 0700, true) &&
            !is_dir($directory)
        ) {

            throw new RuntimeException(
                "Unable to create farm directory"
            );
        }
    }

    $fileName = bin2hex(random_bytes(32)). "." . $document["extension"];

    $destination = $directory . "/" . $fileName;

    if( !move_uploaded_file($document["temp_path"], $destination)){

        throw new RuntimeException(
            "Unable to store farm document"
        );
    }

    return $farmId . "/" . $fileName;
}

function resolveFarmDocumentPath(
    string $relativePath
) : string {

    if(
        !preg_match(
            '/^[1-9][0-9]*\/[a-f0-9]{64}\.(jpg|png|pdf)$/D',
            $relativePath
        )
    ) {

        throw new RuntimeException(
            "Invalid document path"
        );
    }

    $basePath = realpath(FARM_STORAGE_PATH);

    $fullPath = realpath(FARM_STORAGE_PATH . "/" . $relativePath);

    if($basePath === false || $fullPath === false){

        throw new RuntimeException(
            "Documetn not found"
        );
    }

    $basePath = str_replace("\\", "/", $basePath);

    $fullPath = str_replace("\\", "/", $fullPath);

    if (
        !str_starts_with(
            $fullPath,
            rtrim($basePath, "/") . "/"
        ) ||
        !is_file($fullPath)
    ) {

        throw new RuntimeException(
            "Document not found"
        );
    }


    return $fullPath;
}