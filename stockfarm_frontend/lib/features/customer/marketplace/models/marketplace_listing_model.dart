class MarketplaceListingModel {

  final int listingId;
  final int cropId;
  final int farmId;

  final String listingTitle;
  final String cropName;
  final String? cropVariety;
  final String cropCategory;

  final String farmName;
  final String farmerName;

  final String village;
  final String district;
  final String state;

  final String farmingMethod;
  final String cultivationStatus;

  final String cultivationStartDate;
  final String expectedHarvestDate;
  final String purchaseDeadline;

  final double expectedYieldKg;

  final int totalShares;
  final int soldShares;
  final int reservedShares;
  final int availableShares;

  final double pricePerShare;
  final double totalListingValue;
  final String currency;

  final double expectedQuantityPerShare;
  final double? estimatedPricePerKg;

  final int? coverImageId;
  final String? publishedAt;

  const MarketplaceListingModel({
    required this.listingId,
    required this.cropId,
    required this.farmId,
    required this.listingTitle,
    required this.cropName,
    this.cropVariety,
    required this.cropCategory,
    required this.farmName,
    required this.farmerName,
    required this.village,
    required this.district,
    required this.state,
    required this.farmingMethod,
    required this.cultivationStatus,
    required this.cultivationStartDate,
    required this.expectedHarvestDate,
    required this.purchaseDeadline,
    required this.expectedYieldKg,
    required this.totalShares,
    required this.soldShares,
    required this.reservedShares,
    required this.availableShares,
    required this.pricePerShare,
    required this.totalListingValue,
    required this.currency,
    required this.expectedQuantityPerShare,
    this.estimatedPricePerKg,
    this.coverImageId,
    this.publishedAt,
  });

  factory MarketplaceListingModel.fromJson(
    Map<String, dynamic> json,
  ) {

    return MarketplaceListingModel(
      listingId: int.parse(json['listing_id'].toString()),
      cropId: int.parse(json['crop_id'].toString()),
      farmId: int.parse(json['farm_id'].toString()),

      listingTitle: json['listing_title'].toString(),
      cropName: json['crop_name'].toString(),
      cropVariety: json['crop_variety']?.toString(),
      cropCategory: json['crop_category'].toString(),

      farmName: json['farm_name'].toString(),
      farmerName: json['farmer_name'].toString(),

      village: json['village'].toString(),
      district: json['district'].toString(),
      state: json['state'].toString(),

      farmingMethod: json['farming_method'].toString(),
      cultivationStatus:
          json['cultivation_status'].toString(),

      cultivationStartDate:
          json['cultivation_start_date'].toString(),

      expectedHarvestDate:
          json['expected_harvest_date'].toString(),

      purchaseDeadline:
          json['purchase_deadline'].toString(),

      expectedYieldKg: double.parse(
        json['expected_yield_kg'].toString(),
      ),

      totalShares:
          int.parse(json['total_shares'].toString()),

      soldShares:
          int.parse(json['sold_shares'].toString()),

      reservedShares:
          int.parse(json['reserved_shares'].toString()),

      availableShares:
          int.parse(json['available_shares'].toString()),

      pricePerShare: double.parse(
        json['price_per_share'].toString(),
      ),

      totalListingValue: double.parse(
        json['total_listing_value'].toString(),
      ),

      currency: json['currency'].toString(),

      expectedQuantityPerShare: double.parse(
        json['expected_quantity_per_share'].toString(),
      ),

      estimatedPricePerKg: double.tryParse(
        json['estimated_price_per_kg'].toString(),
      ),

      coverImageId: int.tryParse(
        json['cover_image_id'].toString(),
      ),

      publishedAt: json['published_at']?.toString(),
    );
  }

  String get displayName {
    if(cropVariety == null || cropVariety!.trim().isEmpty){
      return cropName;
    }
    return '$cropVariety $cropName';
  }

  String get location {
    return '$village, $district, $state';
  }

  double get soldPercentage {
    if(totalShares == 0) return 0;

    return soldShares / totalShares * 100;
  }

   double get availablePercentage {
    if (totalShares == 0) return 0;

    return availableShares / totalShares * 100;
  }

  String get formattedPrice {
    return '₹${pricePerShare.toStringAsFixed(2)}';
  }

  String get formattedQuantity {
    return '${expectedQuantityPerShare.toStringAsFixed(2)} kg';
  }

  bool get isDeadlineExpired {
    final deadline = DateTime.tryParse(
      '${purchaseDeadline.replaceFirst(' ', 'T')}+05:30',
    );

    if (deadline == null) return true;

    return !deadline.isAfter(DateTime.now());
  }

  bool get canPurchase {
    return availableShares > 0 &&
        !isDeadlineExpired &&
        (
          cultivationStatus == 'planned' ||
          cultivationStatus == 'cultivating'
        );
  }
}

// pagination api response 

class MarketplacePageModel{

   final int totalListings;
  final int page;
  final int perPage;
  final int totalPages;
  final bool hasMore;

  final List<MarketplaceListingModel> listings;

  const MarketplacePageModel({
    required this.totalListings,
    required this.page,
    required this.perPage,
    required this.totalPages,
    required this.hasMore,
    required this.listings,
  });

  factory MarketplacePageModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return MarketplacePageModel(
      totalListings:
          int.parse(json['total_listings'].toString()),

      page: int.parse(json['page'].toString()),

      perPage: int.parse(json['per_page'].toString()),

      totalPages:
          int.parse(json['total_pages'].toString()),

      hasMore: json['has_more'] == true,

      listings: (json['listings'] as List)
          .map(
            (item) => MarketplaceListingModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),
    );
  }
}
