<?php

require_once __DIR__ . '/bootstrap.php';

require_once __DIR__
    . '/../../services/harvest_verification_service.php';

    require_once __DIR__
    . '/../../services/reservation_service.php';

try {

    requireMethod('POST');

    $user = authenticateUser($conn);

    requireRole($user, 'admin');

    $data = getJsonInput();

    $reportId = requireOrderPositiveInteger(
        $data['harvest_report_id'] ?? null,
        'harvest_report_id'
    );

    $report = getHarvestReviewReport(
        $conn,
        $reportId
    );

    cleanupExpiredReservations(
        $conn,
        (int) $report['listing_id']
    );

    $result = approveHarvestReport(
        $conn,
        (int) $user['id'],
        $reportId,
        $data
    );

    sendResponse(
        true,
        'Harvest approved and customer quantities allocated.',
        $result,
        200
    );

} catch (Throwable $e) {

    handleOrderError($e);
}