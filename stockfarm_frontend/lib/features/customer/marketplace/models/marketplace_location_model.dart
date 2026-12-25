class MarketplaceDistrictModel {
  final String district;
  final int totalListings;

  const MarketplaceDistrictModel({
    required this.district,
    required this.totalListings,
  });

  factory MarketplaceDistrictModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return MarketplaceDistrictModel(
      district: json['district'].toString(),

      totalListings: int.parse(
        json['total_listings'].toString(),
      ),
    );
  }
}


class MarketplaceLocationModel {
  final String state;
  final int totalListings;

  final List<MarketplaceDistrictModel> districts;

  const MarketplaceLocationModel({
    required this.state,
    required this.totalListings,
    required this.districts,
  });

  factory MarketplaceLocationModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return MarketplaceLocationModel(
      state: json['state'].toString(),

      totalListings: int.parse(
        json['total_listings'].toString(),
      ),

      districts: (json['districts'] as List)
          .map(
            (item) => MarketplaceDistrictModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),
    );
  }
}