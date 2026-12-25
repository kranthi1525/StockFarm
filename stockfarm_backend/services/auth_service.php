<?php

require_once __DIR__ . "/../helpers/response.php";
require_once __DIR__ . "/../helpers/validation.php";

function registerUser(
    mysqli $conn,
    array $data,
    string $role
): void{

    if(!in_array($role, ["farmer", "customer"], true)){
        sendResponse(false, "Invalid account role", null, 400);
    }

    $requriedFields = [
        "full_name",
        "email",
        "phone",
        "password",
        "confirm_password"
    ];

    foreach ($requriedFields as $field){

        if(!isset($data[$field]) || !is_string($data[$field])){
            sendResponse(
                false,
                "Missing or invalid field: ". $field,
                null,
                422
            );
        }
    }

    $fullName = trim($data["full_name"]);
    $email = strtolower(trim($data["email"]));
    $phone = trim($data["phone"]);
    $password = $data["password"];
    $confirmPassword = $data["confirm_password"];

    if(!isValidName($fullName)){
        sendResponse(false, "Invalid full name", null, 422);
    }

    if(!isValidEmail($email)){
        sendResponse(false, "Invalid email address", null, 422);
    }

    if(!isValidPhone($phone)){
        sendResponse(false, "Invalid mobile number", null, 422);
    }

    if(!isValidPassword($password)){
        sendResponse(false, "Invalid password length", null, 422);
    }

    if($password !== $confirmPassword){
        sendResponse(false, "Password do not match", null, 422);
    }
    

    $phone = "+91" . $phone;

    try{

        $query = "SELECT id FROM users WHERE email = ? OR phone = ? LIMIT 1";
        $stmt = mysqli_prepare($conn, $query);
        
        $stmt->bind_param("ss", $email, $phone);

        $stmt -> execute();

        $stmt->store_result();

        $accountExist = $stmt->num_rows > 0;

        $stmt->close();

        if($accountExist){
            sendResponse(
                false,
                "Email or Phone number already registred",
                null,
                409
            );
        }

        $passwordHash = password_hash($password, PASSWORD_DEFAULT);

        $conn->begin_transaction();

        $query = "INSERT INTO users  (full_name, email, phone, password_hash, role) VALUES (?, ?, ?, ?, ?)";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param($stmt, "sssss", $fullName, $email, $phone, $passwordHash, $role);

        mysqli_stmt_execute($stmt);

        $userId = $conn->insert_id;

        $stmt->close();

        if($role == "farmer"){
            
            $query = "INSERT INTO farmer_profiles (user_id) VALUES (?)";
            $stmt = mysqli_prepare($conn, $query);
        } else {
            
            $query = "INSERT INTO customer_profiles (user_id) VALUES (?)";
            $stmt = mysqli_prepare($conn, $query);
        }

        mysqli_stmt_bind_param($stmt, "i", $userId);

        mysqli_stmt_execute($stmt);

        mysqli_stmt_close($stmt);

        $conn->commit();
    } catch (Throwable $e) {

        $conn->rollback();

        error_log($e->getMessage());

        if (
            $e instanceof mysqli_sql_exception &&
            $e->getCode() === 1062
        ) {
            sendResponse(
                false,
                "Email or mobile number already registered",
                null,
                409
            );
        }

        sendResponse(
            false,
            "Registration failed",
            null,
            500
        );
    }

    sendResponse(

        true,
        "Registration successful",
        [
            "user_id" => $userId,
            "full_name" => $fullName,
            "email" => $email,
            "phone" => $phone,
            "role" => $role
        ],
        201
    );
}


function loginUser(
    mysqli $conn,
    array $data
): void{
    if( !isset($data["email"], $data["password"]) || !is_string($data["email"]) || !is_string($data["password"])){
        sendResponse(
            false,
            "Missing or invalid fields",
            null,
            422
        );
    }

    $email = strtolower(trim($data["email"]));
    $password = $data["password"];

    if(!isValidEmail($email) || empty($password)){
        sendResponse(
            false,
            "Invalid credentials",
            null,
            422
        );
    }

    try{

        $query = "SELECT id, full_name, email, phone,
                         password_hash, role, status
                  FROM users
                  WHERE email = ?
                  LIMIT 1";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param($stmt, "s", $email);

        mysqli_stmt_execute($stmt);

        $result = mysqli_stmt_get_result($stmt);

        $user = mysqli_fetch_assoc($result);

        mysqli_stmt_close($stmt);

        if (!$user || !password_verify($password, $user["password_hash"])) {
            sendResponse(
                false,
                "Invalid email or password",
                null,
                401
            );
        }

        if ($user["status"] !== "active") {
            sendResponse(
                false,
                "Account is not active",
                null,
                403
            );
        }

        $token = bin2hex(random_bytes(32));

        $tokenHash = hash("sha256", $token);

        $userId = $user["id"];

        $query = "INSERT INTO auth_tokens (user_id, token_hash, expires_at) VALUES (?, ?, DATE_ADD(NOW(), INTERVAL 30 DAY))";

        $stmt = mysqli_prepare($conn, $query);

        mysqli_stmt_bind_param($stmt, "is", $userId, $tokenHash);

        mysqli_stmt_execute($stmt);

        mysqli_stmt_close($stmt);


        unset($user["password_hash"]);

        sendResponse(
            true,
            "Login successful",
            [
                "token" => $token,
                "token_type" => "Bearer",
                "expires_in" => 2592000,
                "user" => $user
            ],
            200
        );
    } catch (Throwable $e){

        error_log($e->getMessage());

        sendResponse(
            false,
            "Login failed",
            null,
            500
        );
    }
}
