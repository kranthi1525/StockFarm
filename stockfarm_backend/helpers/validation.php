<?php

function isValidName(String $name): bool{

    $name = trim($name);

    return mb_strlen($name) >= 2 && mb_strlen($name) <= 100;
}


function isValidEmail(string $email): bool {

    return strlen($email) <= 255
        && filter_var($email, FILTER_VALIDATE_EMAIL) !== false;
}

function isValidPhone(string $phone): bool {

    return preg_match('/^[6-9][0-9]{9}$/', $phone) === 1;
}

function isValidPassword(string $password): bool {

    return mb_strlen($password) >= 8
        && strlen($password) <= 72;
}


function isValidText(
    $value,
    int $min,
    int $max
): bool {

    return is_string($value) && mb_strlen(trim($value)) >= $min && mb_strlen(trim($value)) <= $max;
}

function isValidPincode($value): bool{

    return is_string($value) &&  preg_match('/^[1-9][0-9]{5}$/', $value) === 1;
}

function isAllowedValue(
    $value,
    array $allowedValues
): bool{

    return is_string($value) && in_array($value, $allowedValues, true);
    
}
