class HarvestEvidenceModel  {


  final int id;
  final String originalName;
  final String mimetype;
  final int fileSize;

  const HarvestEvidenceModel({

    required this.id,
    required this.originalName,
    required this.mimetype,
    required this.fileSize,
  });

  factory HarvestEvidenceModel.fromJson(
    Map<String, dynamic> json,
  ) {

    return HarvestEvidenceModel(
      id: int.parse(json['id'].toString()),
      originalName: json['original_name'].toString(), 
      mimetype: json['mime_type'].toString(), 
      fileSize: int.parse(json['file_size'].toString()),
    );
  }
}

class HarvestReportModel  {


  final int id;
  final int cropId;
  final double reportedYieldKg;
  final double? verifiedYieldKg;

  final String harvestDate;
  final String? verifiedHarvestDate;
  final String description;
  final String verificationStatus;
  final String? reviewRemarks;
  final String? reviewedAt;
  final String submittedAt;

  HarvestReportModel({

    required this.id,
    required this.cropId,
    required this.reportedYieldKg,
    required this.verifiedYieldKg,

    required this.harvestDate,
    required this.verifiedHarvestDate,
    required this.description,
    required this.verificationStatus,
    required this.reviewRemarks,
    required this.reviewedAt,
    required this.submittedAt
  });

  factory HarvestReportModel.fromJson(
    Map<String, dynamic> json
  ){

    return HarvestReportModel(
      id: int.parse(json['id'].toString()),
      cropId: int.parse(json['crop_id'].toString()),

      reportedYieldKg: double.parse(
        json['reported_yield_kg'].toString(),
      ),

      verifiedYieldKg: json['verified_yield_kg'] == null
          ? null
          : double.parse(
              json['verified_yield_kg'].toString(),
            ),

      harvestDate: json['harvest_date'].toString(),

      verifiedHarvestDate: json['verified_harvest_date']?.toString(),

      description: json['description'].toString(),

      verificationStatus: json['verification_status'].toString(),

      reviewRemarks: json['review_remarks']?.toString(),

      reviewedAt: json['reviewed_at']?.toString(),

      submittedAt: json['submitted_at'].toString(),
    );
  }

  bool get isPending => verificationStatus == 'pending';
  bool get isApproved => verificationStatus == 'approved';
  bool get isRejected => verificationStatus == 'rejected';
}

class HarvestModel {


  final int cropId;
  final int listingId;

  final String cropName;
  final String farmName;
  final String cultivationStatus;
  final String listingStatus;
  final String cultivationStartDate;

  final double expectedYieldKg;
  final double? actualYieldKg;

  final int totalShares;
  final int soldShares;
  final int reservedShares;

  final HarvestReportModel? report;
  final List<HarvestEvidenceModel> evidence;
  final bool canSubmit;
  final bool canUploadEvidence;

  HarvestModel({

    required this.cropId,
    required this.listingId,

    required this.cropName,
    required this.farmName,
    required this.cultivationStatus,
    required this.listingStatus,
    required this.cultivationStartDate,

    required this.expectedYieldKg,
    required this.actualYieldKg,
    required this.totalShares,
    required this.soldShares,
    required this.reservedShares,

    required this.report,
    required this.evidence,
    required this.canSubmit,
    required this.canUploadEvidence,
  });

  factory HarvestModel.fromJson(
    Map<String, dynamic> json
  ){

    final crop = Map<String, dynamic>.from(json['crop']);

    return HarvestModel(cropId: int.parse(crop['crop_id'].toString()),

      listingId: int.parse(crop['listing_id'].toString()),

      cropName: crop['crop_name'].toString(),
      farmName: crop['farm_name'].toString(),

      cultivationStatus: crop['cultivation_status'].toString(),

      listingStatus: crop['listing_status'].toString(),

      cultivationStartDate: crop['cultivation_start_date'].toString(),

      expectedYieldKg: double.parse(crop['expected_yield_kg'].toString()),

      actualYieldKg: crop['actual_yield_kg'] == null
          ? null
          : double.parse(
              crop['actual_yield_kg'].toString(),
            ),

      totalShares: int.parse(crop['total_shares'].toString()),

      soldShares: int.parse(crop['sold_shares'].toString(),),

      reservedShares: int.parse(crop['reserved_shares'].toString(),),

      report: json['harvest_report'] == null
          ? null
          : HarvestReportModel.fromJson(
              Map<String, dynamic>.from(
                json['harvest_report'],
              ),
            ),

      evidence: (json['evidence'] as List? ?? [])
          .map(
            (item) => HarvestEvidenceModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),

      canSubmit: json['can_submit'] == true,

      canUploadEvidence: json['can_upload_evidence'] == true,
    );
  }

   double? get actualQuantityPerShare {
    if (actualYieldKg == null || totalShares <= 0) {
      return null;
    }

    return actualYieldKg! / totalShares;
  }

  double? get estimatedCustomerAllocation {
    final perShare = actualQuantityPerShare;

    return perShare == null
        ? null
        : perShare * soldShares;
  }

  double? get estimatedFarmerAllocation {
    final perShare = actualQuantityPerShare;

    return perShare == null
        ? null
        : perShare * (totalShares - soldShares);
  }
}
