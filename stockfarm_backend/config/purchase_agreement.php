<?php

define('PURCHASE_AGREEMENT_VERSION', '1.0-test');

define('ORDER_RESERVATION_MINUTES', 15);

define('PURCHASE_AGREEMENT_TITLE', 'Harvest Share Purchase Agreement');

function getPurchaseAgreement(): array{

    return [
        'version'=> PURCHASE_AGREEMENT_VERSION,

        'title' => PURCHASE_AGREEMENT_TITLE,

        'conditions' => [
            [
                'title' => 'Proportional Harvest Allocation',
                'description' => 'The purchaser is entitled to a proportional share '
                    . 'of the actual verified crop harvest based on '
                    . 'the number of shares purchased.'
            ],

            [
                'title' => 'Estimated Yield',
                'description' =>  'The estimated harvest quantity is not guaranteed. '
                    . 'Actual harvest quantity may increase or decrease.'
            ],

            [
                'title' => 'Agricultural Risks',
                'description' =>
                    'Cultivation may be affected by natural disasters, '
                    . 'weather conditions, pests, diseases and other '
                    . 'genuine agricultural hazards.'
            ],

            [
                'title' => 'Verified Crop Failure',
                'description' =>
                    'In case of complete crop failure, StockFarm will '
                    . 'conduct an independent verification, including '
                    . 'physical inspection where necessary.'
            ],

            [
                'title' => 'Farmer Compensation',
                'description' =>
                    'For independently verified complete crop failure, '
                    . 'eligible farmer compensation may be deducted '
                    . 'from collected payments. Compensation shall not '
                    . 'exceed verified eligible losses or 50 percent '
                    . 'of collected crop payments, whichever is lower.'
            ],

            [
                'title' => 'Customer Refund',
                'description' =>
                    'The remaining eligible amount shall be refunded '
                    . 'proportionally to purchasers. Fraudulent claims '
                    . 'and deliberate non-delivery shall not qualify '
                    . 'for farmer compensation.'
            ],

            [
                'title' => 'Farmer Settlement',
                'description' =>
                    'Farmer proceeds shall normally become eligible '
                    . 'for settlement after verified delivery and '
                    . 'resolution of applicable disputes.'
            ],

            [
                'title' => 'No Guaranteed Financial Return',
                'description' =>
                    'Crop shares represent rights to agricultural '
                    . 'produce and do not represent company equity '
                    . 'or guaranteed financial returns.'
            ],

            [
                'title' => 'Test Environment',
                'description' =>
                    'This version of StockFarm uses test payments '
                    . 'and simulated financial settlements.'
            ]
        ],


        'maximum_disaster_compensation_percentage' => 50,

        'reservation_minutes' => ORDER_RESERVATION_MINUTES
    ];


}

function getPurchaseAgreementText(): string {

    $agreement = getPurchaseAgreement();

    $text = $agreement['title']. "\n";
    $text .= 'Version:' . $agreement['version'] . "\n\n";

    foreach ($agreement['conditions'] as $index => $condition) {

        $text .= ($index + 1) . '. ';
        $text .= $condition['title'] . "\n";
        $text .= $condition['description'] . "\n\n";
    }

    return trim($text);
}