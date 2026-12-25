class ApiConstants {

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://ibeconf.com/stockfarm_backend/api',
  );

  static const String registerFarmer = '/auth/register_farmer.php';

  static const String registerCustomer = '/auth/register_customer.php';

  static const String login = '/auth/login.php';

  static const String me = '/auth/me.php';

  static const String logout = '/auth/logout.php';

  static const Duration timeout = Duration(seconds: 15);

  // farmer verification endpoints

  static const String createApplication = '/verification/create_application.php';

  static const String getApplication = '/verification/get_application.php';

  static const String saveApplication = '/verification/save_application.php';

  static const String uploaDocument = '/verification/upload_document.php';

  static const String viewDocument = '/verification/view_document.php';

  static const String deleteDocument = '/verification/delete_document.php';

  static const String submitApplication = '/verification/submit_application.php';

  // farm managment apis 

  static const String createFarm = '/farms/create_farm.php';

  static const String getFarms = '/farms/get_farms.php';

  static const String getFarm = '/farms/get_farm.php';

  static const String updateFarm = '/farms/update_farm.php';

  static const String uploadFarmDocument = '/farms/upload_document.php';

  static const String viewFarmerDocument = '/farms/view_document.php';

  static const String deleteFarmDocument = '/farms/delete_document.php';

  static const String submitFarm = '/farms/submit_farm.php';

  static const String deactivateFarm = '/farms/deactivate_farm.php';

  // Crop registration

static const String getApprovedFarms = '/crops/get_approved_farms.php';

static const String createCrop = '/crops/create_crop.php';

static const String getCrops = '/crops/get_crops.php';

static const String getCrop = '/crops/get_crop.php';

static const String updateCrop = '/crops/update_crop.php';


// Crop image management

static const String uploadCropImage = '/crops/upload_image.php';

static const String viewCropImage = '/crops/view_image.php';

static const String deleteCropImage = '/crops/delete_image.php';


// Share listing management

static const String saveCropListing = '/crops/save_listing.php';

static const String submitCropListing = '/crops/submit_listing.php';

static const String deactivateCrop = '/crops/deactivate_crop.php';

static const String pauseCropListing = '/crops/pause_listing.php';

static const String resumeCropListing = '/crops/resume_listing.php';


// Cultivation management

static const String addCultivationUpdate = '/crops/add_update.php';

static const String getCultivationUpdates = '/crops/get_updates.php';

static const String viewCultivationUpdateImage = '/crops/view_update_image.php';

static const String updateCultivationStatus = '/crops/update_cultivation_status.php';

// Customer Marketplace

static const String getMarketplaceListings = '/marketplace/get_listings.php';

static const String getMarketplaceListing = '/marketplace/get_listing.php';

static const String getMarketplaceLocations = '/marketplace/get_locations.php';

static const String viewMarketplaceImage = '/marketplace/view_image.php';


// Customer Order APIs

static const String getPurchaseAgreement = '/orders/get_agreement.php';

static const String createOrder = '/orders/create_order.php';

static const String getOrder = '/orders/get_order.php';

static const String cancelOrder = '/orders/cancel_order.php';


static const String createPayment = '/payment/create_payment.php';

static const String verifyPayment = '/payment/verify_payment.php';

static const String paymentStatus = '/payment/payment_status.php';

static const String getOrders = '/orders/get_orders.php';

static const String getOrderUpdates = '/orders/get_order_updates.php';

static const String viewOrderUpdateImage = '/orders/view_update_image.php';

// Farmer sales and earnings

static const String getFarmerEarnings = '/sales/get_earnings.php';

static const String getFarmerCropSales = '/sales/get_crop_sales.php';

static const String getFarmerSaleOrders = '/sales/get_sale_orders.php';

// HARVEST MANAGEMENT


static const String submitHarvest = '/harvests/submit_harvest.php';

static const String getHarvest = '/harvests/get_harvest.php';

static const String uploadHarvestEvidence = '/harvests/upload_evidence.php';

static const String viewHarvestEvidence = '/harvests/view_evidence.php';



static const String selectFulfilment = '/deliveries/select_fulfilment.php';

static const String getDelivery = '/deliveries/get_delivery.php';

static const String submitDeliveryQuotation = '/deliveries/submit_quotation.php';

static const String acceptDeliveryQuotation = '/deliveries/accept_quotation.php';

static const String confirmPickup = '/deliveries/confirm_pickup.php';

static const String markPickupReady = '/deliveries/mark_ready.php';

static const String dispatchDelivery = '/deliveries/dispatch_delivery.php';

static const String generateDeliveryOtp = '/deliveries/generate_otp.php';

static const String verifyDeliveryOtp = '/deliveries/verify_otp.php';

static const String reportDisaster = '/disasters/report_disaster.php';

static const String getRefund = '/refunds/get_refund.php';
}