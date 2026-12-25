<?php

require_once __DIR__ . "/response.php";

function requireMethod(string $method): void{

    if($_SERVER["REQUEST_METHOD"] !== $method){

        header("Allow: ". $method);
        
        sendResponse(
            false,
            "Method not allowed",
            null,
            405
        );
    }
}

function getJsonInput(): array{

    $rawData = file_get_contents("php://input");

    $data = json_decode($rawData, true);

    if(
        json_last_error() !== JSON_ERROR_NONE || !is_array($data)
    ){
        sendResponse(
            false,
            "Invalid JSON request",
            null,
            400
        );
    }
    return $data;
}
