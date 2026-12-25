<?php

require_once __DIR__ . '/bootstrap.php';

require_once __DIR__
    . '/../../services/harvest_verification_service.php';

try {

    requireMethod('POST');

    $user = authenticateUser($conn);

    requireRole($user, 'admin');

    $data = getJsonInput();

    $reportId = requireOrderPositiveInteger(
        $data['harvest_report_id'] ?? null,
        'harvest_report_id'
    );

    $remarks = (string) (
        $data['review_remarks'] ?? ''
    );

    $result = rejectHarvestReport(
        $conn,
        (int) $user['id'],
        $reportId,
        $remarks
    );

    sendResponse(
        true,
        'Harvest report rejected.',
        $result,
        200
    );

} catch (Throwable $e) {

    handleOrderError($e);
}