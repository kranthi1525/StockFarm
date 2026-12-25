class CropModel {
  final int id;
  final int farmId;

  final String farmName;
  final String cropCategory;
  final String cropName;
  final String? cropVariety;
  final String? description;

  final double cultivationArea;
  final String landAreaUnit;

  final String farmingMethod;
  final String? irrigationType;

  final String cultivationStartDate;
  final String expectedHarvestDate;

  final double expectedYieldKg;
  final double? actualYieldKg;

  final String cultivationStatus;
  final String? actualHarvestDate;

  final bool isActive;

  final String verificationStatus;
  final String listingStatus;

  final String? createdAt;
  final String? updatedAt;

  const CropModel({
    required this.id,
    required this.farmId,
    required this.farmName,
    required this.cropCategory,
    required this.cropName,
    this.cropVariety,
    this.description,
    required this.cultivationArea,
    required this.landAreaUnit,
    required this.farmingMethod,
    this.irrigationType,
    required this.cultivationStartDate,
    required this.expectedHarvestDate,
    required this.expectedYieldKg,
    this.actualYieldKg,
    required this.cultivationStatus,
    this.actualHarvestDate,
    required this.isActive,
    required this.verificationStatus,
    required this.listingStatus,
    this.createdAt,
    this.updatedAt,
  });

  factory CropModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return CropModel(
      id: int.parse(json['id'].toString()),

      farmId: int.parse(
        json['farm_id'].toString(),
      ),

      farmName: json['farm_name'] ?? '',

      cropCategory: json['crop_category'],

      cropName: json['crop_name'],

      cropVariety: json['crop_variety'],

      description: json['description'],

      cultivationArea: double.parse(
        json['cultivation_area'].toString(),
      ),

      landAreaUnit: json['land_area_unit'],

      farmingMethod:
          json['farming_method'] ?? 'conventional',

      irrigationType: json['irrigation_type'],

      cultivationStartDate:
          json['cultivation_start_date'],

      expectedHarvestDate:
          json['expected_harvest_date'],

      expectedYieldKg: double.parse(
        json['expected_yield_kg'].toString(),
      ),

      actualYieldKg: double.tryParse(
        json['actual_yield_kg'].toString(),
      ),

      cultivationStatus:
          json['cultivation_status'] ?? 'planned',

      actualHarvestDate:
          json['actual_harvest_date'],

      isActive: json['is_active'] == true ||
          json['is_active'].toString() == '1',

      verificationStatus:
          json['verification_status'] ?? 'draft',

      listingStatus:
          json['listing_status'] ?? 'unpublished',

      createdAt: json['created_at'],

      updatedAt: json['updated_at'],
    );
  }

  // Verification status helpers

  bool get isDraft =>
      verificationStatus == 'draft';

  bool get isPending =>
      verificationStatus == 'pending';

  bool get isApproved =>
      verificationStatus == 'approved';

  bool get isRejected =>
      verificationStatus == 'rejected';

  // Listing status helpers

  bool get isPublished =>
      listingStatus == 'published';

  bool get isPaused =>
      listingStatus == 'paused';

  bool get isClosed =>
      listingStatus == 'closed';

  // Cultivation status helpers

  bool get isPlanned =>
      cultivationStatus == 'planned';

  bool get isCultivating =>
      cultivationStatus == 'cultivating';

  bool get isHarvestReady =>
      cultivationStatus == 'harvest_ready';

  bool get isHarvested =>
      cultivationStatus == 'harvested';

  bool get isCompleted =>
      cultivationStatus == 'completed';

  // Editing permissions

  bool get isEditable =>
      isActive && (isDraft || isRejected);

  bool get canAddUpdate =>
      isActive &&
      isApproved &&
      (isPlanned ||
          isCultivating ||
          isHarvestReady);

  bool get canStartCultivation =>
      isActive && isApproved && isPlanned;

  bool get canMarkHarvestReady =>
      isActive && isApproved && isCultivating;

  String get formattedArea =>
      '$cultivationArea $landAreaUnit';

  String get displayName {
    if (cropVariety == null ||
        cropVariety!.trim().isEmpty) {
      return cropName;
    }

    return '$cropName - $cropVariety';
  }

  int get cultivationDuration {
    final start = DateTime.parse(
      cultivationStartDate,
    );

    final end = DateTime.parse(
      expectedHarvestDate,
    );

    return end.difference(start).inDays;
  }
}