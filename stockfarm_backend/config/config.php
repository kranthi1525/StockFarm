<?php

define(
    "PRIVATE_STORAGE_PATH",
    "C:/xampp/stockfarm_private"
);

define(
    "VERIFICATION_STORAGE_PATH",
    PRIVATE_STORAGE_PATH . "/verifications"
);

define("MAX_IMAGE_SIZE", 5 * 1024 * 1024);

define("MAX_DOCUMENT_SIZE", 10 * 1024 * 1024);

define("MAX_VERIFICATION_DOCUMENTS", 20);

define("MAX_VERIFICATION_TOTAL_SIZE", 50 * 1024 * 1024);

define("VERIFICATION_DECLARATION_VERSION", "1.0");

define(
    "FARM_STORAGE_PATH",
    PRIVATE_STORAGE_PATH . "/farms"
);

define("MAX_FARM_DOCUMENTS", 15);

define("MAX_FARM_TOTAL_SIZE", 50 * 1024 * 1024);

// Crop Management Configuration

define(
    "CROP_STORAGE_PATH",
    PRIVATE_STORAGE_PATH . "/crops"
);

define(
    "CROP_IMAGE_STORAGE_PATH",
    CROP_STORAGE_PATH . "/images"
);

define(
    "CULTIVATION_UPDATE_STORAGE_PATH",
    CROP_STORAGE_PATH . "/updates"
);

define("MAX_CROP_IMAGES", 5);

define(
    "MAX_CROP_IMAGE_SIZE",
    5 * 1024 * 1024
);

define(
    "MAX_CROP_TOTAL_IMAGE_SIZE",
    25 * 1024 * 1024
);

define("TOTAL_CROP_SHARES", 100);

define(
    "CROP_UPDATE_STORAGE_PATH",
    PRIVATE_STORAGE_PATH . "/crops/updates"
);

define(
    "MAX_CROP_UPDATE_IMAGE_SIZE",
    5 * 1024 * 1024
);

define(
    'HARVEST_STORAGE_PATH',
    PRIVATE_STORAGE_PATH . '/harvests'
);

define(
    'HARVEST_EVIDENCE_STORAGE_PATH',
    HARVEST_STORAGE_PATH . '/evidence'
);

define('MAX_HARVEST_IMAGE_SIZE', 5 * 1024 * 1024);

define('MAX_HARVEST_IMAGES', 3);