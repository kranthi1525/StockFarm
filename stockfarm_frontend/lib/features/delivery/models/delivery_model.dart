
class DeliveryModel {
  final int id;
  final int orderId;

  final String fulfilmentMethod;
  final String deliveryStatus;

  final String? recipientName;
  final String? recipientPhone;
  final String? addressLine;
  final String? village;
  final String? district;
  final String? state;
  final String? pincode;

  final String? preferredPickupDate;
  final String? scheduledPickupAt;

  final double? deliveryDistanceKm;
  final int? deliveryChargePaise;

  final String? quotationRemarks;
  final int quotationVersion;

  final String? quotationCreatedAt;
  final String? quotationAcceptedAt;

  final String? trackingReference;
  final String? dispatchedAt;
  final String? completedAt;

  const DeliveryModel({
    required this.id,
    required this.orderId,
    required this.fulfilmentMethod,
    required this.deliveryStatus,
    this.recipientName,
    this.recipientPhone,
    this.addressLine,
    this.village,
    this.district,
    this.state,
    this.pincode,
    this.preferredPickupDate,
    this.scheduledPickupAt,
    this.deliveryDistanceKm,
    this.deliveryChargePaise,
    this.quotationRemarks,
    required this.quotationVersion,
    this.quotationCreatedAt,
    this.quotationAcceptedAt,
    this.trackingReference,
    this.dispatchedAt,
    this.completedAt,
  });

  static int _int(dynamic value) {
    return int.parse(value.toString());
  }

  static double? _double(dynamic value) {
    return value == null
        ? null
        : double.parse(value.toString());
  }

  factory DeliveryModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return DeliveryModel(
      id: _int(json['id']),
      orderId: _int(json['order_id']),

      fulfilmentMethod:
          json['fulfilment_method'].toString(),

      deliveryStatus:
          json['delivery_status'].toString(),

      recipientName: json['recipient_name']?.toString(),
      recipientPhone: json['recipient_phone']?.toString(),
      addressLine: json['address_line']?.toString(),
      village: json['village']?.toString(),
      district: json['district']?.toString(),
      state: json['state']?.toString(),
      pincode: json['pincode']?.toString(),

      preferredPickupDate:
          json['preferred_pickup_date']?.toString(),

      scheduledPickupAt:
          json['scheduled_pickup_at']?.toString(),

      deliveryDistanceKm:
          _double(json['delivery_distance_km']),

      deliveryChargePaise:
          json['delivery_charge_paise'] == null
              ? null
              : _int(json['delivery_charge_paise']),

      quotationRemarks:
          json['quotation_remarks']?.toString(),

      quotationVersion:
          _int(json['quotation_version'] ?? 0),

      quotationCreatedAt:
          json['quotation_created_at']?.toString(),

      quotationAcceptedAt:
          json['quotation_accepted_at']?.toString(),

      trackingReference:
          json['tracking_reference']?.toString(),

      dispatchedAt:
          json['dispatched_at']?.toString(),

      completedAt:
          json['completed_at']?.toString(),
    );
  }

  bool get isPickup =>
      fulfilmentMethod == 'pickup';

  bool get isHomeDelivery =>
      fulfilmentMethod == 'delivery';

  bool get isQuotationPending =>
      deliveryStatus == 'quotation_pending';

  bool get isQuotationReceived =>
      deliveryStatus == 'quotation_received';

  bool get isAwaitingPayment =>
      deliveryStatus == 'awaiting_payment';

  bool get isPickupRequested =>
      deliveryStatus == 'pickup_requested';

  bool get isPreparing =>
      deliveryStatus == 'preparing';

  bool get isReadyForPickup =>
      deliveryStatus == 'ready_for_pickup';

  bool get isDispatched =>
      deliveryStatus == 'dispatched';

  bool get isCompleted =>
      deliveryStatus == 'completed';

  bool get isDisputed =>
      deliveryStatus == 'disputed';

  double? get deliveryCharge =>
      deliveryChargePaise == null
          ? null
          : deliveryChargePaise! / 100;

  String get formattedDeliveryCharge =>
      deliveryCharge == null
          ? 'Awaiting quotation'
          : '₹${deliveryCharge!.toStringAsFixed(2)}';

  String get methodLabel =>
      isPickup ? 'Farm Pickup' : 'Home Delivery';

  String get fullAddress {
    return [
      addressLine,
      village,
      district,
      state,
      pincode,
    ]
        .where(
          (value) =>
              value != null &&
              value.trim().isNotEmpty,
        )
        .join(', ');
  }

  String get statusLabel {
    switch (deliveryStatus) {
      case 'quotation_pending':
        return 'Awaiting Transportation Quotation';

      case 'quotation_received':
        return 'Quotation Received';

      case 'awaiting_payment':
        return 'Awaiting Delivery Payment';

      case 'pickup_requested':
        return 'Pickup Requested';

      case 'preparing':
        return 'Preparing Your Produce';

      case 'ready_for_pickup':
        return 'Ready for Pickup';

      case 'dispatched':
        return 'Out for Delivery';

      case 'completed':
        return 'Collection Completed';

      case 'disputed':
        return 'Under Review';

      default:
        return 'Unknown Status';
    }
  }
}


// Complete response from get_delivery.php.
class DeliveryDetailsModel {
  final int orderId;
  final String orderNumber;

  final String cropName;
  final String? cropVariety;

  final String farmName;
  final String farmVillage;
  final String farmDistrict;
  final String farmState;
  final String farmPincode;

  final double? actualQuantityKg;

  final String orderStatus;
  final String paymentStatus;
  final String cultivationStatus;

  final DeliveryModel? delivery;
  final String deliveryStatus;

  final bool canSelectFulfilment;
  final bool canSubmitQuotation;
  final bool canAcceptQuotation;

  final bool canConfirmPickup;
  final bool canMarkReady;
  final bool canDispatch;

  const DeliveryDetailsModel({
    required this.orderId,
    required this.orderNumber,
    required this.cropName,
    this.cropVariety,
    required this.farmName,
    required this.farmVillage,
    required this.farmDistrict,
    required this.farmState,
    required this.farmPincode,
    this.actualQuantityKg,
    required this.orderStatus,
    required this.paymentStatus,
    required this.cultivationStatus,
    this.delivery,
    required this.deliveryStatus,
    required this.canSelectFulfilment,
    required this.canSubmitQuotation,
    required this.canAcceptQuotation,

    this.canConfirmPickup = false,
    this.canMarkReady = false,
    this.canDispatch = false,
  });

  factory DeliveryDetailsModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final order = Map<String, dynamic>.from(
      json['order'] as Map,
    );

    return DeliveryDetailsModel(
      orderId: int.parse(
        order['order_id'].toString(),
      ),

      orderNumber:
          order['order_number'].toString(),

      cropName: order['crop_name'].toString(),

      cropVariety:
          order['crop_variety']?.toString(),

      farmName: order['farm_name'].toString(),

      farmVillage:
          order['farm_village'].toString(),

      farmDistrict:
          order['farm_district'].toString(),

      farmState:
          order['farm_state'].toString(),

      farmPincode:
          order['farm_pincode'].toString(),

      actualQuantityKg:
          order['actual_quantity_kg'] == null
              ? null
              : double.parse(
                  order['actual_quantity_kg']
                      .toString(),
                ),

      orderStatus:
          order['order_status'].toString(),

      paymentStatus:
          order['payment_status'].toString(),

      cultivationStatus:
          order['cultivation_status'].toString(),

      delivery: json['delivery'] == null
          ? null
          : DeliveryModel.fromJson(
              Map<String, dynamic>.from(
                json['delivery'] as Map,
              ),
            ),

      deliveryStatus:
          json['delivery_status'].toString(),

      canSelectFulfilment:
          json['can_select_fulfilment'] == true,

      canSubmitQuotation:
          json['can_submit_quotation'] == true,

      canAcceptQuotation:
          json['can_accept_quotation'] == true,

      canConfirmPickup:
          json['can_confirm_pickup'] == true,

      canMarkReady:
          json['can_mark_ready'] == true,

      canDispatch:
          json['can_dispatch'] == true,
    );
  }

  String get displayName {
    if (cropVariety == null ||
        cropVariety!.trim().isEmpty) {
      return cropName;
    }

    return '$cropName - $cropVariety';
  }

  String get farmLocation =>
      '$farmVillage, $farmDistrict, '
      '$farmState - $farmPincode';

  bool get hasDelivery => delivery != null;

  String get statusLabel =>
      delivery?.statusLabel ??
      'Awaiting Collection Selection';
}
