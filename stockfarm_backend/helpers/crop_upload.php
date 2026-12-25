<?php

require_once __DIR__ . "/../config/config.php";

function validateCropImage(array $file): array{

    if(
        !isset($file["error"] )|| $file["error"]!== UPLOAD_ERR_OK
    ){

        throw new InvalidArgumentException(
            "Image upload failed"
        );
    }

    $tempPath = $file["tmp_name"] ?? "";

    if(!is_string($tempPath) || !is_uploaded_file($tempPath)){
        throw new InvalidArgumentException(
            "Invalid upload image"
        );
    }

    $fileSize = filesize($tempPath);

    if(
        $fileSize === false ||
        $fileSize <= 0 ||
        $fileSize > MAX_CROP_IMAGE_SIZE
    ) {

        throw new InvalidArgumentException(
            "Image size must not exceed 5 MB"
        );
    }

    // detect actual meme type 

    $finfo = new finfo(FILEINFO_MIME_TYPE);

    $mimeType = $finfo -> file($tempPath);

    $allowedTypes = [
        "image/jpeg" => "jpg",
        "image/png" => "png"
    ];

    if(!isset($allowedTypes[$mimeType])){

        throw new InvalidArgumentException(
            "Only JPG and PNG images are allowed"
        );
    }

    // Validate actual image content.

    $imageInfo = @getimagesize($tempPath);

    if (
        $imageInfo === false ||
        $imageInfo["mime"] !== $mimeType ||
        $imageInfo[0] > 10000 ||
        $imageInfo[1] > 10000
    ) {
        throw new InvalidArgumentException(
            "Invalid image or unsupported dimensions"
        );
    }


    // Sanitize original filename.

    $originalName = basename(
        str_replace(
            "\\",
            "/",
            $file["name"] ?? "image"
        )
    );

    $originalName = preg_replace(
        '/[^a-zA-Z0-9._-]/',
        '_',
        $originalName
    );

    $originalName = substr(
        $originalName,
        0,
        200
    );

    return [
        "original_name" => $originalName,
        "temp_path" => $tempPath,
        "mime_type" => $mimeType,
        "file_size" => $fileSize,
        "extension" => $allowedTypes[$mimeType]
    ];
}

function storeCropImage(
    int $cropId,
    array $image
): string {

    $directory =
        CROP_IMAGE_STORAGE_PATH . "/" . $cropId;

    if (!is_dir($directory)) {

        if (
            !mkdir($directory, 0750, true) &&
            !is_dir($directory)
        ) {

            throw new RuntimeException(
                "Unable to create crop image directory"
            );
        }
    }


    $fileName = bin2hex(
        random_bytes(32)
    ) . "." . $image["extension"];

    $destination =
        $directory . "/" . $fileName;


    if (!move_uploaded_file(
        $image["temp_path"],
        $destination
    )) {

        throw new RuntimeException(
            "Unable to store crop image"
        );
    }


    return $cropId . "/" . $fileName;
}

function resolveCropImagePath(
    string $relativePath
): string {

    if (!preg_match(
        '/^[1-9][0-9]*\/[a-f0-9]{64}\.(jpg|png)$/D',
        $relativePath
    )) {

        throw new RuntimeException(
            "Invalid image path"
        );
    }


    $basePath = realpath(
        CROP_IMAGE_STORAGE_PATH
    );

    $fullPath = realpath(
        CROP_IMAGE_STORAGE_PATH .
        "/" .
        $relativePath
    );


    if (
        $basePath === false ||
        $fullPath === false
    ) {

        throw new RuntimeException(
            "Image not found"
        );
    }


    $basePath = str_replace(
        "\\",
        "/",
        $basePath
    );

    $fullPath = str_replace(
        "\\",
        "/",
        $fullPath
    );


    if (
        !str_starts_with(
            $fullPath,
            $basePath . "/"
        ) ||
        !is_file($fullPath)
    ) {

        throw new RuntimeException(
            "Invalid stored image"
        );
    }

    return $fullPath;
}

function storeCultivationImage(
    int $cropId,
    array $image
): string {

    $directory = CROP_UPDATE_STORAGE_PATH . "/" . $cropId;

    if(!is_dir($directory)){

        if(
            !mkdir($directory, 0750, true) && !is_dir($directory)
        ){

            throw new RuntimeException(
                "Unable to create update image directory"
            );

        }
    }

    $fileName = bin2hex(
        random_bytes(32)
    ). ".". $image["extension"];

    $destination = $directory . "/" . $fileName;
    if (!move_uploaded_file(
        $image["temp_path"],
        $destination
    )) {

        throw new RuntimeException(
            "Unable to store cultivation image"
        );
    }

    return $cropId . "/" . $fileName;
}

function resolveCultivationImagePath(
    string $relativePath
): string {

    if (!preg_match(
        '/^[1-9][0-9]*\/[a-f0-9]{64}\.(jpg|png)$/D',
        $relativePath
    )) {

        throw new RuntimeException(
            "Invalid cultivation image path"
        );
    }

    $basePath = realpath(
        CROP_UPDATE_STORAGE_PATH
    );

    $fullPath = realpath(
        CROP_UPDATE_STORAGE_PATH .
        "/" .
        $relativePath
    );

    if (
        $basePath === false ||
        $fullPath === false
    ) {

        throw new RuntimeException(
            "Cultivation image not found"
        );
    }

    $basePath = str_replace(
        "\\",
        "/",
        $basePath
    );

    $fullPath = str_replace(
        "\\",
        "/",
        $fullPath
    );

    if (
        !str_starts_with(
            $fullPath,
            $basePath . "/"
        ) ||
        !is_file($fullPath)
    ) {

        throw new RuntimeException(
            "Invalid cultivation image"
        );
    }

    return $fullPath;
}
