<?php
require_once __DIR__.'/bootstrap.php';
$token=$_SESSION['token']??'';
$admin=$token?one($conn,"SELECT u.id,u.full_name,u.email FROM users u JOIN auth_tokens t ON t.user_id=u.id WHERE t.token_hash=? AND t.revoked_at IS NULL AND t.expires_at>NOW() AND u.role='admin' AND u.status='active'",[hash('sha256',$token)]):null;
if(!$admin){unset($_SESSION['token']);go('login.php');}
