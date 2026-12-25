<?php

require_once __DIR__ . '/../../config/database.php';

require_once __DIR__ . '/../../helpers/request.php';
require_once __DIR__ . '/../../helpers/response.php';

require_once __DIR__ . '/../../middleware/auth.php';

require_once __DIR__ . '/../../config/purchase_agreement.php';

require_once __DIR__ . '/../../services/order_service.php';


// Use UTC for new order and payment timestamps.
$conn->query("SET time_zone = '+00:00'");


function authenticateOrderRequest(
    mysqli $conn,
    string $method
): array {

    requireMethod($method);

    $user = authenticateUser($conn);

    requireRole($user, 'customer');

    return $user;
}


function handleOrderError(Throwable $e): void
{
    if ($e instanceof OrderException) {

        sendResponse(
            false,
            $e->getMessage(),
            null,
            $e->getHttpStatus()
        );

        return;
    }

    // MySQL deadlock or lock timeout.
    if (
        $e instanceof mysqli_sql_exception
        && in_array(
            (int) $e->getCode(),
            [1205, 1213],
            true
        )
    ) {
        sendResponse(
            false,
            'Order is temporarily busy. '
            . 'Please retry using the same request key.',
            null,
            503
        );

        return;
    }

    error_log(
        '[StockFarm Orders] '
        . $e->getMessage()
        . ' in '
        . $e->getFile()
        . ':'
        . $e->getLine()
    );

    sendResponse(
        false,
        'Unable to process order request',
        null,
        500
    );
}