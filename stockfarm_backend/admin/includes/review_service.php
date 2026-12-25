<?php
function reviewLocal($conn,$admin,$module,$id,$decision,$remarks){
 if(!in_array($module,['farmer_verifications','farms','crop_listings'],true)||!in_array($decision,['approve','reject'],true))throw new RuntimeException('Unsupported review');
 $approved=$decision==='approve';$status=$approved?'approved':'rejected';$sc=$module==='farmer_verifications'?'status':'verification_status';
 $conn->begin_transaction();try{
 $r=one($conn,"SELECT * FROM `$module` WHERE id=? FOR UPDATE",[$id]);if(!$r||$r[$sc]!=='pending')throw new RuntimeException('Record is no longer pending.');
 if($module==='farmer_verifications'){
 require_once __DIR__.'/../../services/verification_service.php';
 $profile=one($conn,'SELECT fp.*,u.status account_status FROM farmer_profiles fp JOIN users u ON u.id=fp.user_id WHERE fp.id=? FOR UPDATE',[$r['farmer_id']]);if(!$profile||$profile['verification_status']!=='pending')throw new RuntimeException('Farmer profile is not pending.');
 if($approved){if($profile['account_status']!=='active'||!(int)$r['declaration_accepted'])throw new RuntimeException('Active account and accepted declaration required.');$errors=validateApplicationForSubmission($conn,$r);if($errors)throw new RuntimeException('Incomplete application: '.implode('; ',$errors));}
 $s=$conn->prepare('UPDATE farmer_profiles SET verification_status=?,verified_at='.($approved?'NOW()':'NULL').' WHERE id=?');$s->execute([$approved?'verified':'rejected',$r['farmer_id']]);
 }elseif($module==='farms'&&$approved){require_once __DIR__.'/../../services/farm_service.php';$owner=one($conn,'SELECT fp.verification_status,u.status FROM farmer_profiles fp JOIN users u ON u.id=fp.user_id WHERE fp.id=? FOR UPDATE',[$r['farmer_id']]);if(!$owner||$owner['verification_status']!=='verified'||$owner['status']!=='active'||!(int)$r['is_active'])throw new RuntimeException('Active verified farmer and farm required.');$errors=validateFarmForSubmission($conn,$r);if($errors)throw new RuntimeException('Incomplete farm: '.implode('; ',$errors));
 }elseif($module==='crop_listings'){
 if((int)$r['sold_shares']||(int)$r['reserved_shares']||$r['listing_status']!=='unpublished')throw new RuntimeException('Listing is not eligible for review.');
 if($approved){require_once __DIR__.'/../../services/listing_service.php';$owner=one($conn,'SELECT f.farmer_id,fp.verification_status,u.status FROM crops c JOIN farms f ON f.id=c.farm_id JOIN farmer_profiles fp ON fp.id=f.farmer_id JOIN users u ON u.id=fp.user_id WHERE c.id=? FOR UPDATE',[$r['crop_id']]);if(!$owner||$owner['verification_status']!=='verified'||$owner['status']!=='active')throw new RuntimeException('Active verified farmer required.');$crop=getOwnedCrop($conn,(int)$owner['farmer_id'],(int)$r['crop_id'],true);if(!$crop||!(int)$crop['is_active'])throw new RuntimeException('Inactive crop');$errors=validateListingForSubmission($conn,$crop,$r);if($errors)throw new RuntimeException('Incomplete listing: '.implode('; ',$errors));$farm=getApprovedOwnedFarmForUpdate($conn,(int)$owner['farmer_id'],(int)$crop['farm_id']);if(!$farm)throw new RuntimeException('Approved farm required');$allocation=validateCropLandAllocation($conn,$farm,$crop,(int)$r['crop_id']);if(!$allocation['valid'])throw new RuntimeException($allocation['message']);}
 }
 $extra=$module==='crop_listings'?($approved?",listing_status='published',published_at=NOW()":",listing_status='unpublished'"):'';
 $s=$conn->prepare("UPDATE `$module` SET `$sc`=?,reviewed_by=?,reviewed_at=NOW(),review_remarks=? $extra WHERE id=? AND `$sc`='pending'");$s->execute([$status,$admin,$remarks,$id]);if($s->affected_rows!==1)throw new RuntimeException('Review conflict');$conn->commit();
 }catch(Throwable $e){$conn->rollback();throw $e;}
}
