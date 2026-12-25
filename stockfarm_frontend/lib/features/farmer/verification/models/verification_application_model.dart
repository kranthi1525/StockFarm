class VerificationApplicationModel {

  final int id;
  final int farmerId;

  // personal information
  final String? fullName;
  final String? residentialAddress;
  final String? village;
  final String? district;
  final String? state;
  final String? pincode;
  final String? identityProofType;

  // Agricultural information
  final int? farmingExperience;
  final String? farmingOccupation;
  final String? farmerCategory;
  final String? majorCrops;
  final String? farmingPractice;
  final String? farmingDescription;

  // Land information
  final int? numberOfFields;
  final double? totalLandArea;
  final String? landAreaUnit;
  final String? landOwnershipType;
  final String? landVillage;
  final String? landDistrict;
  final String? landState;
  final double? latitude;
  final double? longitude;

  // declaration
  final bool declarationAccepted;
  final String? declarationVersion;
  final String? declarationAcceptedAt;

  // application status
  final String status;
  final String? submittedAt;
  final String? reviewedAt;
  final String? reviewRemarks;

  final String? createdAt;
  final String? updatedAt;

  const VerificationApplicationModel({

    required this.id,
    required this.farmerId,

    this.fullName,
    this.residentialAddress,
    this.village,
    this.district,
    this.state,
    this.pincode,
    this.identityProofType,

    this.farmingExperience,
    this.farmingOccupation,
    this.farmerCategory,
    this.majorCrops,
    this.farmingPractice,
    this.farmingDescription,

    this.numberOfFields,
    this.totalLandArea,
    this.landAreaUnit,
    this.landOwnershipType,
    this.landVillage,
    this.landDistrict,
    this.landState,
    this.latitude,
    this.longitude,

    required this.declarationAccepted,
    this.declarationVersion,
    this.declarationAcceptedAt,

    required this.status,
    this.submittedAt,
    this.reviewedAt,
    this.reviewRemarks,

    this.createdAt,
    this.updatedAt,
  });

  factory VerificationApplicationModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return VerificationApplicationModel(
      id: int.parse(json['id'].toString()), 
      farmerId: int.parse(json['farmer_id'].toString()), 
      
      fullName: json['fullName'],
      residentialAddress: json['residential_address'],
      village: json['village'],
      district: json['district'],
      state: json['state'],
      pincode: json['pincode'],
      identityProofType: json['identity_proof_type'],

      // Agricultural information
      farmingExperience:
          int.tryParse(json['farming_experience'].toString()),
      farmingOccupation: json['farming_occupation'],
      farmerCategory: json['farmer_category'],
      majorCrops: json['major_crops'],
      farmingPractice: json['farming_practice'],
      farmingDescription: json['farming_description'],

      // Land information
      numberOfFields:
          int.tryParse(json['number_of_fields'].toString()),
      totalLandArea:
          double.tryParse(json['total_land_area'].toString()),
      landAreaUnit: json['land_area_unit'],
      landOwnershipType: json['land_ownership_type'],
      landVillage: json['land_village'],
      landDistrict: json['land_district'],
      landState: json['land_state'],
      latitude:
          double.tryParse(json['latitude'].toString()),
      longitude:
          double.tryParse(json['longitude'].toString()),

      // Declaration
      declarationAccepted:
          json['declaration_accepted'] == true ||
          json['declaration_accepted'].toString() == '1',

      declarationVersion: json['declaration_version'],
      declarationAcceptedAt: json['declaration_accepted_at'],

      // Application status
      status: json['status'] as String,
      submittedAt: json['submitted_at'],
      reviewedAt: json['reviewed_at'],
      reviewRemarks: json['review_remarks'],

      createdAt: json['created_at'],
      updatedAt: json['updated_at'],
    );
  }

  bool get isDraft => status == 'draft';

  bool get isPending => status == 'pending';

  bool get isApproved => status == 'approved';

  bool get isRejected => status == 'rejected';

  bool get canEdit => isDraft;
}