class OrderModel {


  final int id;
  final String orderNumber;

  final int customerId;
  final int listingId;
  final int cropId;
  
  final String listingTitle;
  final String cropName;
  final String? cropVariety;

  final String farmName;
  final String village;
  final String district;
  final String state;

  final int shares;
  final int totalSharesSnapshot;

  final int pricePerSharePaise;
  final int totalAmountPaise;



  final String currency;

  final double expectedYieldKg;
  final double expectedQuantityKg;
  final double? actualQuantityKg;
  
  final String expectedHarvestDate;
  final String cultivationStatus;

   final String orderStatus;
  final String paymentStatus;
  final String reservationStatus;

  final DateTime reservationExpiresAt;

  final String agreementVersion;

  final bool canContinuePayment;

  final int platformFeeBps;
final int platformFeePaise;

  const OrderModel({
    required this.id,
    required this.orderNumber,
    required this.customerId,
    required this.listingId,
    required this.cropId,
    required this.listingTitle,
    required this.cropName,
    this.cropVariety,
    required this.farmName,
    required this.village,
    required this.district,
    required this.state,
    required this.shares,
    required this.totalSharesSnapshot,
    required this.pricePerSharePaise,
    required this.totalAmountPaise,
    required this.currency,
    required this.expectedYieldKg,
    required this.expectedQuantityKg,
    this.actualQuantityKg,
    required this.expectedHarvestDate,
    required this.cultivationStatus,
    required this.orderStatus,
    required this.paymentStatus,
    required this.reservationStatus,
    required this.reservationExpiresAt,
    required this.agreementVersion,
    required this.canContinuePayment,
    this.platformFeeBps = 0,
    this.platformFeePaise = 0,
  });

  factory OrderModel.fromJson(
    Map<String, dynamic> json,
  ){

    return OrderModel(
      id: int.parse(json['id'].toString()),

      orderNumber: json['order_number'].toString(),

      customerId:
          int.parse(json['customer_id'].toString()),

      listingId:
          int.parse(json['listing_id'].toString()),

      cropId:
          int.parse(json['crop_id'].toString()),

      listingTitle:
          json['listing_title'].toString(),

      cropName:
          json['crop_name'].toString(),

      cropVariety:
          json['crop_variety']?.toString(),

      farmName:
          json['farm_name'].toString(),

      village:
          json['village'].toString(),

      district:
          json['district'].toString(),

      state:
          json['state'].toString(),

      shares:
          int.parse(json['shares'].toString()),

      totalSharesSnapshot: int.parse(
        json['total_shares_snapshot'].toString(),
      ),

      pricePerSharePaise: int.parse(
        json['price_per_share_paise'].toString(),
      ),

      totalAmountPaise: int.parse(
        json['total_amount_paise'].toString(),
      ),

      currency: json['currency'].toString(),

      expectedYieldKg: double.parse(
        json['expected_yield_kg'].toString(),
      ),

      expectedQuantityKg: double.parse(
        json['expected_quantity_kg'].toString(),
      ),

      actualQuantityKg:
          json['actual_quantity_kg'] == null
              ? null
              : double.parse(
                  json['actual_quantity_kg'].toString(),
                ),

      expectedHarvestDate:
          json['expected_harvest_date'].toString(),

      cultivationStatus:
          json['cultivation_status'].toString(),

      orderStatus:
          json['order_status'].toString(),

      paymentStatus:
          json['payment_status'].toString(),

      reservationStatus:
          json['reservation_status'].toString(),

      reservationExpiresAt: DateTime.parse(
        json['reservation_expires_at_utc'].toString(),
      ).toUtc(),

      agreementVersion:
          json['agreement_version'].toString(),

      canContinuePayment:
          json['can_continue_payment'] == true ||
          json['can_continue_payment'] == 1 ||
          json['can_continue_payment'] == '1',

      platformFeeBps: int.parse(
        (json['platform_fee_bps'] ?? 0).toString(),
      ),

      platformFeePaise: int.parse(
        (json['platform_fee_paise'] ?? 0).toString(),
      ),
    );
  }

  // computed properties 

  double get pricePerShare => pricePerSharePaise / 100 ;
  
  double get totalAmount => totalAmountPaise / 100 ;

   String get formattedPricePerShare =>
      '₹${pricePerShare.toStringAsFixed(2)}';

  String get formattedTotalAmount =>
      '₹${totalAmount.toStringAsFixed(2)}';

  double get ownershipPercentage {
    if (totalSharesSnapshot <= 0) return 0;

    return (shares / totalSharesSnapshot) * 100;
  }

  String get displayName {
    if (cropVariety == null ||
        cropVariety!.trim().isEmpty) {
      return cropName;
    }

    return '$cropName - $cropVariety';
  }

  String get location =>
      '$village, $district, $state';

  bool get isPendingPayment =>
      orderStatus == 'pending_payment';

  bool get isConfirmed =>
      orderStatus == 'confirmed';

  bool get isPaid =>
      paymentStatus == 'paid';

  bool get isCancelled =>
      orderStatus == 'cancelled';

  bool get isCompleted =>
      orderStatus == 'completed';

  bool get isCropFailed =>
      orderStatus == 'crop_failed';

  bool get isReserved =>
      reservationStatus == 'reserved';

  bool get isReservationExpired =>
      !reservationExpiresAt.isAfter(
        DateTime.now().toUtc(),
      );

  bool get isExpired =>
      orderStatus == 'expired' ||
      (isPendingPayment && isReservationExpired);

  bool get canPay =>
      canContinuePayment &&
      isPendingPayment &&
      isReserved &&
      !isReservationExpired;

  bool get canRequestCancellation =>
      isPendingPayment &&
      paymentStatus == 'pending' &&
      isReserved;

  Duration get remainingReservationTime {
    final remaining = reservationExpiresAt.difference(
      DateTime.now().toUtc(),
    );

    return remaining.isNegative
        ? Duration.zero
        : remaining;
  }

  String get statusLabel {
    if (isExpired) return 'Reservation Expired';

    switch (orderStatus) {
      case 'pending_payment':
        return 'Pending Payment';

      case 'confirmed':
        return 'Confirmed';

      case 'cancelled':
        return 'Cancelled';

      case 'completed':
        return 'Completed';

      case 'crop_failed':
        return 'Crop Failed';

      default:
        return orderStatus;
    }
  }


  // Platform fee percentage
double get platformFeePercentage =>
    platformFeeBps / 100;

// Platform fee in rupees
double get platformFee =>
    platformFeePaise / 100;

// Final payable amount in paise
int get payableAmountPaise =>
    totalAmountPaise + platformFeePaise;

// Final payable amount in rupees
double get payableAmount =>
    payableAmountPaise / 100;

// Formatted platform fee
String get formattedPlatformFee =>
    '₹${platformFee.toStringAsFixed(2)}';

// Formatted payable amount
String get formattedPayableAmount =>
    '₹${payableAmount.toStringAsFixed(2)}';

}