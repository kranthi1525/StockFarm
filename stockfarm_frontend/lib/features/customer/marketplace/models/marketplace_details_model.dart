import 'marketplace_listing_model.dart';


class MarketplaceImageModel {
  final int id;
  final int cropId;
  final String? caption;
  final int displayOrder;

  const MarketplaceImageModel({
    required this.id,
    required this.cropId,
    this.caption,
    required this.displayOrder,
  });

  factory MarketplaceImageModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return MarketplaceImageModel(
      id: int.parse(json['id'].toString()),

      cropId: int.parse(json['crop_id'].toString()),

      caption: json['caption']?.toString(),

      displayOrder: int.parse(
        json['display_order'].toString(),
      ),
    );
  }
}


class MarketplaceDetailsModel {
  final MarketplaceListingModel listing;

  final String? description;

  final double cultivationArea;
  final String landAreaUnit;

  final String? irrigationType;
  final String? soilType;
  final String pincode;

  final int totalUpdates;
  final int? latestProgress;

  final List<MarketplaceImageModel> images;

  final int minimumShares;
  final int maximumShares;

  final bool yieldIsEstimated;
  final String yieldNotice;

  const MarketplaceDetailsModel({
    required this.listing,
    this.description,
    required this.cultivationArea,
    required this.landAreaUnit,
    this.irrigationType,
    this.soilType,
    required this.pincode,
    required this.totalUpdates,
    this.latestProgress,
    required this.images,
    required this.minimumShares,
    required this.maximumShares,
    required this.yieldIsEstimated,
    required this.yieldNotice,
  });

  factory MarketplaceDetailsModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final listingJson = Map<String, dynamic>.from(
      json['listing'],
    );

    final purchaseJson = Map<String, dynamic>.from(
      json['purchase_information'],
    );

    return MarketplaceDetailsModel(
      listing: MarketplaceListingModel.fromJson(
        listingJson,
      ),

      description:
          listingJson['description']?.toString(),

      cultivationArea: double.parse(
        listingJson['cultivation_area'].toString(),
      ),

      landAreaUnit:
          listingJson['land_area_unit'].toString(),

      irrigationType:
          listingJson['irrigation_type']?.toString(),

      soilType:
          listingJson['soil_type']?.toString(),

      pincode:
          listingJson['pincode'].toString(),

      totalUpdates: int.parse(
        listingJson['total_updates'].toString(),
      ),

      latestProgress: int.tryParse(
        listingJson['latest_progress'].toString(),
      ),

      images: (json['images'] as List)
          .map(
            (item) => MarketplaceImageModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),

      minimumShares: int.parse(
        purchaseJson['minimum_shares'].toString(),
      ),

      maximumShares: int.parse(
        purchaseJson['maximum_shares'].toString(),
      ),

      yieldIsEstimated:
          purchaseJson['yield_is_estimated'] == true,

      yieldNotice:
          purchaseJson['yield_notice'].toString(),
    );
  }

  double calculatePurchaseAmount(int shares) {
    return listing.pricePerShare * shares;
  }

  double calculateExpectedQuantity(int shares) {
    if (listing.totalShares <= 0) return 0;

    return listing.expectedYieldKg *
        shares /
        listing.totalShares;
  }
}