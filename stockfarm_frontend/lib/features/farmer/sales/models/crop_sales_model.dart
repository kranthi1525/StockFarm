class CropSalesModel {
  final int listingId;
  final int cropId;

  final String listingTitle;
  final String cropName;
  final String? cropVariety;
  final String farmName;

  final String cultivationStatus;
  final String listingStatus;
  final String verificationStatus;
  final String expectedHarvestDate;

  final int totalShares;
  final int soldShares;
  final int reservedShares;
  final int availableShares;

  final double pricePerShare;
  final double totalListingValue;

  final int confirmedOrders;
  final int totalCustomers;
  final int grossSalesPaise;

  const CropSalesModel({
    required this.listingId,
    required this.cropId,
    required this.listingTitle,
    required this.cropName,
    required this.cropVariety,
    required this.farmName,
    required this.cultivationStatus,
    required this.listingStatus,
    required this.verificationStatus,
    required this.expectedHarvestDate,
    required this.totalShares,
    required this.soldShares,
    required this.reservedShares,
    required this.availableShares,
    required this.pricePerShare,
    required this.totalListingValue,
    required this.confirmedOrders,
    required this.totalCustomers,
    required this.grossSalesPaise,
  });

  factory CropSalesModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return CropSalesModel(
      listingId: (json['listing_id'] as num).toInt(),
      cropId: (json['crop_id'] as num).toInt(),

      listingTitle: json['listing_title'] as String,
      cropName: json['crop_name'] as String,
      cropVariety: json['crop_variety'] as String?,
      farmName: json['farm_name'] as String,

      cultivationStatus:
          json['cultivation_status'] as String,

      listingStatus:
          json['listing_status'] as String,

      verificationStatus:
          json['verification_status'] as String,

      expectedHarvestDate:
          json['expected_harvest_date'] as String,

      totalShares:
          (json['total_shares'] as num).toInt(),

      soldShares:
          (json['sold_shares'] as num).toInt(),

      reservedShares:
          (json['reserved_shares'] as num).toInt(),

      availableShares:
          (json['available_shares'] as num).toInt(),

      pricePerShare:
          (json['price_per_share'] as num).toDouble(),

      totalListingValue:
          (json['total_listing_value'] as num).toDouble(),

      confirmedOrders:
          (json['confirmed_orders'] as num).toInt(),

      totalCustomers:
          (json['total_customers'] as num).toInt(),

      grossSalesPaise:
          (json['gross_sales_paise'] as num).toInt(),
    );
  }

  String get displayName =>
      cropVariety == null || cropVariety!.trim().isEmpty
          ? cropName
          : '$cropVariety $cropName';

  double get grossSales => grossSalesPaise / 100;

  double get soldPercentage =>
      totalShares == 0
          ? 0
          : soldShares / totalShares * 100;

  double get soldFraction =>
      totalShares == 0
          ? 0
          : (soldShares / totalShares)
              .clamp(0.0, 1.0)
              .toDouble();

  String get formattedGrossSales =>
      '₹${grossSales.toStringAsFixed(2)}';

  String get formattedPricePerShare =>
      '₹${pricePerShare.toStringAsFixed(2)}';
}


class CropSalesPageModel {
  final List<CropSalesModel> listings;
  final int currentPage;
  final int totalRecords;
  final bool hasMore;

  const CropSalesPageModel({
    required this.listings,
    required this.currentPage,
    required this.totalRecords,
    required this.hasMore,
  });

  factory CropSalesPageModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final pagination = json['pagination'];

    return CropSalesPageModel(
      listings: (json['listings'] as List)
          .map(
            (item) => CropSalesModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),

      currentPage:
          (pagination['current_page'] as num).toInt(),

      totalRecords:
          (pagination['total_records'] as num).toInt(),

      hasMore: pagination['has_more'] as bool,
    );
  }
}