class CropListingModel {
  final int id;
  final int cropId;

  final String listingTitle;

  final int totalShares;
  final int soldShares;
  final int reservedShares;
  final int availableShares;

  final double pricePerShare;
  final double totalListingValue;

  final String currency;
  final String purchaseDeadline;

  final String verificationStatus;
  final String listingStatus;

  final String? submittedAt;
  final String? reviewedAt;
  final String? reviewRemarks;
  final String? publishedAt;
  final String? closedAt;

  const CropListingModel({
    required this.id,
    required this.cropId,
    required this.listingTitle,
    required this.totalShares,
    required this.soldShares,
    required this.reservedShares,
    required this.availableShares,
    required this.pricePerShare,
    required this.totalListingValue,
    required this.currency,
    required this.purchaseDeadline,
    required this.verificationStatus,
    required this.listingStatus,
    this.submittedAt,
    this.reviewedAt,
    this.reviewRemarks,
    this.publishedAt,
    this.closedAt,
  });

  factory CropListingModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return CropListingModel(
      id: int.parse(json['id'].toString()),

      cropId: int.parse(
        json['crop_id'].toString(),
      ),

      listingTitle: json['listing_title'],

      totalShares: int.parse(
        json['total_shares'].toString(),
      ),

      soldShares: int.parse(
        json['sold_shares'].toString(),
      ),

      reservedShares: int.parse(
        json['reserved_shares'].toString(),
      ),

      availableShares: int.parse(
        json['available_shares'].toString(),
      ),

      pricePerShare: double.parse(
        json['price_per_share'].toString(),
      ),

      totalListingValue: double.parse(
        json['total_listing_value'].toString(),
      ),

      currency: json['currency'] ?? 'INR',

      purchaseDeadline:
          json['purchase_deadline'],

      verificationStatus:
          json['verification_status'],

      listingStatus: json['listing_status'],

      submittedAt: json['submitted_at'],

      reviewedAt: json['reviewed_at'],

      reviewRemarks: json['review_remarks'],

      publishedAt: json['published_at'],

      closedAt: json['closed_at'],
    );
  }

  double get soldPercentage =>
      totalShares > 0
          ? soldShares / totalShares * 100
          : 0;

  double get reservedPercentage =>
      totalShares > 0
          ? reservedShares / totalShares * 100
          : 0;

  double get availablePercentage =>
      totalShares > 0
          ? availableShares / totalShares * 100
          : 0;

  double get soldValue =>
      soldShares * pricePerShare;

  double get remainingValue =>
      availableShares * pricePerShare;

  double expectedQuantityPerShare(
    double expectedYieldKg,
  ) {
    if (totalShares == 0) return 0;

    return expectedYieldKg / totalShares;
  }

  double estimatedPricePerKg(
    double expectedYieldKg,
  ) {
    if (expectedYieldKg <= 0) return 0;

    return totalListingValue / expectedYieldKg;
  }

  bool get isApproved =>
      verificationStatus == 'approved';

  bool get isPublished =>
      listingStatus == 'published';

  bool get isPaused =>
      listingStatus == 'paused';

  bool get isSoldOut =>
      soldShares >= totalShares;

  bool get isDeadlineExpired {
    // Backend deadline is stored in IST.

    final deadline = DateTime.tryParse(
      '${purchaseDeadline.replaceFirst(' ', 'T')}+05:30',
    );

    if (deadline == null) return true;

    return !deadline.isAfter(DateTime.now());
  }

  bool get canPause =>
      isApproved && isPublished;

  bool get canResume =>
      isApproved &&
      isPaused &&
      !isDeadlineExpired &&
      availableShares > 0;
}