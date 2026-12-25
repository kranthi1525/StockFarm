<?php


require_once __DIR__ . "/../../config/database.php";
require_once __DIR__ . "/../../helpers/request.php";
require_once __DIR__ . "/../../services/auth_service.php";

requireMethod("POST");

$data = getJsonInput();

registerUser($conn, $data, "farmer");
