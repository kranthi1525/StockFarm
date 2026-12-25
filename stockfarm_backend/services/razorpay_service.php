<?php
require_once __DIR__ . '/../config/razorpay.php';

function razorpayRequest(
    string $method,
    string $endpoint,
    ?array $data = null
): array {

    $url = RAZORPAY_BASE_URL . $endpoint;

    $ch = curl_init($url);

    curl_setopt_array($ch, [
        CURLOPT_RETURNTRANSFER => true,

        CURLOPT_CUSTOMREQUEST => strtoupper($method),

        CURLOPT_USERPWD => RAZORPAY_KEY_ID . ':' . RAZORPAY_KEY_SECRET,

        CURLOPT_HTTPAUTH => CURLAUTH_BASIC,

        CURLOPT_HTTPHEADER => [
            'Content-Type: application/json',
            'Accept: application/json'
        ],

        CURLOPT_CONNECTTIMEOUT => 10,

        CURLOPT_TIMEOUT => 30,
        CURLOPT_SSL_VERIFYPEER => true,

        CURLOPT_SSL_VERIFYHOST => 2
    ]);

    if($data != null){

        curl_setopt(
            $ch,
            CURLOPT_POSTFIELDS,
            json_encode($data, JSON_THROW_ON_ERROR)
        );
    }

    $response = curl_exec($ch);

    $httpStatus = curl_getinfo(
        $ch,
        CURLINFO_HTTP_CODE
    );

    $curlError = curl_error($ch);

    curl_close($ch);

    if($response === false){

        error_log('Razorpay cURL Error: '. $curlError);

        throw new RuntimeException(
            'Unable to connect to Razorpay'
        );
    }

    $result = json_decode($response, true);

    if(!is_array($result)){

        throw new RuntimeException(
            'Invalid response from Razorpay'
        );
    }

     if ($httpStatus < 200 || $httpStatus >= 300) {

        $message = $result['error']['description']
            ?? 'Razorpay request failed';

        error_log(
            'Razorpay Error [' . $httpStatus . ']: '
            . $message
        );

        throw new RuntimeException(
            'Razorpay request failed',
            $httpStatus
        );
    }

    return $result;
}