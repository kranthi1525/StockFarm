class FarmModel {

  final int id;

  final int? farmerId;

  final String farmName;

  final String? description;

  final double landArea;

  final String landAreaUnit;

  final String ownershipType;

  final String? soilType;

  final String? irrigationType;

  final String village;

  final String district;

  final String state;

  final String pincode;

  final double? latitude;

  final double? longitude;

  final String verificationStatus;

  final bool isActive;

  final String? submittedAt;

  final String? reviewedAt;

  final String? reviewRemarks;

  final String? createdAt;

  final String? updatedAt;


   const FarmModel({
    required this.id,
    this.farmerId,
    required this.farmName,
    this.description,
    required this.landArea,
    required this.landAreaUnit,
    required this.ownershipType,
    this.soilType,
    this.irrigationType,
    required this.village,
    required this.district,
    required this.state,
    required this.pincode,
    this.latitude,
    this.longitude,
    required this.verificationStatus,
    required this.isActive,
    this.submittedAt,
    this.reviewedAt,
    this.reviewRemarks,
    this.createdAt,
    this.updatedAt,
  });


  factory FarmModel.fromJson(
    Map<String, dynamic> json,
  ) {

    return FarmModel(
      
      id : int.parse(json['id'].toString()),

      farmerId: int.tryParse(json['farmer_id']?.toString() ?? '',),

      farmName: json['farm_name'] as String,

      description: json['description']?.toString(),

      landArea: double.parse(
        json['land_area'].toString(),
      ),

      landAreaUnit:
          json['land_area_unit'] as String,

      ownershipType:
          json['ownership_type'] as String,

      soilType: json['soil_type']?.toString(),

      irrigationType:
          json['irrigation_type']?.toString(),

      village: json['village'] as String,

      district: json['district'] as String,

      state: json['state'] as String,

      pincode: json['pincode'].toString(),

      latitude: double.tryParse(
        json['latitude']?.toString() ?? '',
      ),

      longitude: double.tryParse(
        json['longitude']?.toString() ?? '',
      ),

      verificationStatus:
          json['verification_status'] as String,

      isActive:
          json['is_active'] == true ||
          json['is_active'].toString() == '1',

      submittedAt:
          json['submitted_at']?.toString(),

      reviewedAt:
          json['reviewed_at']?.toString(),

      reviewRemarks:
          json['review_remarks']?.toString(),

      createdAt:
          json['created_at']?.toString(),

      updatedAt:
          json['updated_at']?.toString(),
    );
    
  }

  // computed Properties 


  bool get isDraft => verificationStatus == 'draft';

  bool get isPending => verificationStatus == 'pending';

  bool get isApproved => verificationStatus == 'approved';

  bool get isRejected => verificationStatus == 'rejected';

  bool get isEditable => isActive && (isDraft || isRejected);

  bool get canRegisterCrop => isActive && isApproved;

  String get location => '$village, $district, $state';

  String get fromattedArea {
     final area = landArea
        .toStringAsFixed(4)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');

    final unit = landArea == 1
        ? landAreaUnit
        : '${landAreaUnit}s';

    return '$area $unit';
  }
}