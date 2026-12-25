<?php

require_once __DIR__ . '/bootstrap.php';

try {

    $user = authenticateHarvestRequest(
        $conn,
        'POST'
    );

    requireVerifiedFarmer(
        $conn,
        $user['id']
    );

    $reportId = requireOrderPositiveInteger(
        $_POST['harvest_report_id'] ?? null,
        'harvest_report_id'
    );

    if (!isset($_FILES['image'])) {
        throw new OrderException(
            'Evidence image is required.',
            400
        );
    }

    $data = uploadHarvestEvidence(
        $conn,
        (int) $user['id'],
        $reportId,
        $_FILES['image']
    );

    sendResponse(
        true,
        'Evidence uploaded successfully.',
        $data,
        201
    );

} catch (Throwable $e) {

    handleOrderError($e);
}