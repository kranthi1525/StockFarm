<?php
require_once __DIR__.'/../config/config.php';
require_once __DIR__.'/../../config/database.php';
require_once __DIR__.'/../config/modules.php';
require_once __DIR__.'/api_client.php';
require_once __DIR__.'/functions.php';
ini_set('session.use_strict_mode','1');
session_set_cookie_params(['httponly'=>true,'samesite'=>'Strict','secure'=>!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS']!=='off']);
session_start();
header('Cache-Control: no-store'); header('X-Content-Type-Options: nosniff'); header('X-Frame-Options: SAMEORIGIN'); header('Referrer-Policy: no-referrer');
$_SESSION['csrf']??=bin2hex(random_bytes(32));
$base=rtrim(str_replace('\\','/',dirname($_SERVER['SCRIPT_NAME'])), '/');
if(in_array(basename($base),['pages','actions'],true))$base=dirname($base);
