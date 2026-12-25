<?php
$sections=['dashboard'=>'Dashboard','farmer_verifications'=>'Farmer verification','farms'=>'Farm verification','crop_listings'=>'Crop approvals','harvest_reports'=>'Harvest verification','disaster_reports'=>'Disaster reports','orders'=>'Orders','payments'=>'Payments','order_deliveries'=>'Deliveries','disaster_refunds'=>'Refunds','settlements'=>'Settlements','users'=>'Users'];
$fields=[ 'farmer_verifications'=>['id','farmer_id','user_id','open_farmer_id','verification_status','status','review_remarks','created_at'], 'farms'=>['id','farmer_id','farm_name','village','district','state','land_area','land_area_unit','ownership_type','verification_status','review_remarks'], 'crop_listings'=>['id','crop_id','listing_title','price_per_share','sold_shares','verification_status','listing_status','review_remarks'], 'harvest_reports'=>['id','crop_id','reported_yield_kg','harvest_date','description','verification_status','verified_yield_kg','review_remarks'], 'disaster_reports'=>['id','crop_id','disaster_type','description','estimated_loss_paise','verification_status','farmer_compensation_paise','customer_refund_paise','review_remarks'], 'orders'=>['id','order_number','customer_id','listing_id','shares','total_amount_paise','order_status','payment_status','actual_quantity_kg'], 'payments'=>['id','order_id','gateway_payment_id','amount_paise','payment_mode','payment_status'], 'order_deliveries'=>['id','order_id','fulfilment_method','delivery_status','delivery_charge_paise','tracking_reference','completed_at'], 'disaster_refunds'=>['id','order_id','original_amount_paise','refund_amount_paise','refund_status','gateway_refund_id','failure_reason'], 'users'=>['id','full_name','email','phone','role','status'] ];
$fields['farmer_verifications']=['id','full_name','district','state','major_crops','status','submitted_at'];
$fields['farms']=['id','farm_name','district','state','land_area','land_area_unit','verification_status'];
$fields['crop_listings']=['id','listing_title','price_per_share','sold_shares','verification_status','listing_status'];
$reviewTables=['farmer_verifications','farms','crop_listings','harvest_reports','disaster_reports'];
$attachments=[
 'verification'=>['verification_documents','verification_id','file_path','mime_type',VERIFICATION_STORAGE_PATH],
 'farm'=>['farm_documents','farm_id','file_path','mime_type',FARM_STORAGE_PATH],
 'crop'=>['crop_images','crop_id','file_path','mime_type',CROP_IMAGE_STORAGE_PATH],
 'update'=>['cultivation_updates','crop_id','image_path','image_mime_type',CROP_UPDATE_STORAGE_PATH],
 'harvest'=>['harvest_evidence','harvest_report_id','file_path','mime_type',HARVEST_EVIDENCE_STORAGE_PATH],
];
