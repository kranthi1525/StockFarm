<?php
require_once __DIR__.'/bootstrap.php';
require_once __DIR__.'/../../services/settlement_service.php';
try { $user=authenticateSalesRequest($conn,'POST'); $id=(int)$user['id']; requireVerifiedFarmer($conn,$user); $result=settlementSaveBank($conn,$id,getJsonInput()); sendResponse(true,'Success',$result); } catch(InvalidArgumentException $e){sendResponse(false,$e->getMessage(),null,422);} catch(Throwable $e){handleOrderError($e);}
