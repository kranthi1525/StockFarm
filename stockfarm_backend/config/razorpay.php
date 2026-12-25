<?php

$razorpayCredentials = require
    'C:/xampp/stockfarm_private/razorpay_credentials.php';

define('RAZORPAY_KEY_ID', $razorpayCredentials['key_id']);

define('RAZORPAY_KEY_SECRET', $razorpayCredentials['key_secret']);

define('RAZORPAY_MODE', 'test');

define('RAZORPAY_BASE_URL', 'https://api.razorpay.com/v1');

if (!str_starts_with(RAZORPAY_KEY_ID, 'rzp_test_')) {
    throw new RuntimeException(
        'Only Razorpay test credentials are permitted.'
    );
}

unset($razorpayCredentials);