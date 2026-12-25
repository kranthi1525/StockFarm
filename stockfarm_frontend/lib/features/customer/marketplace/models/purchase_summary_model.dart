import 'marketplace_details_model.dart';

class PurchaseSummaryModel {

  final MarketplaceDetailsModel details;
  final int selectedShares;

  const PurchaseSummaryModel({

    required this.details,
    required this.selectedShares,
  });


  int get listingId => details.listing.listingId;

  int get cropId => details.listing.cropId;

  double get pricePerShare => details.listing.pricePerShare;

  int get pricePerSharePaise => (pricePerShare * 100).round();

  int get subtotalPaise => pricePerSharePaise * selectedShares;

  double get subtotal => subtotalPaise / 100;

  double get ownershipPercentage {

    final totalShares = details.listing.totalShares;

    if(totalShares <= 0) return 0;

    return selectedShares / totalShares * 100;

  }

  double get expectedQuantity {
    return details.calculateExpectedQuantity(
      selectedShares,
    );
  }

  bool get isValid{

    return details.listing.canPurchase && 
    selectedShares >= details.minimumShares && 
    selectedShares <= details.maximumShares && 
    selectedShares <= details.listing.availableShares;
  }

  String get formattedSubtotal {
    return '₹${subtotal.toStringAsFixed(2)}';
  }

  Map<String, dynamic> toOrderRequest(){
    return {
      'listing_id' : listingId,
      'shares': selectedShares,
    };
  }
}