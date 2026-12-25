class CultivationUpdateModel {

  final int id;
  final int cropId;

  final String updateType;
  final String title;
  final String description;

  final int? progressPercentage;

  final bool hasImage;
  final String? createdAt;

  const CultivationUpdateModel({
    required this.id,
    required this.cropId,
    required this.updateType,
    required this.title,
    required this.description,
    this.progressPercentage,
    required this.hasImage,
    this.createdAt,
  });

  factory CultivationUpdateModel.fromJson(
    Map<String, dynamic> json,
  ){

    return CultivationUpdateModel(
      id: int.parse(json['id'].toString()),
      cropId: int.parse(json['crop_id'].toString()),
      updateType: json['update_type'] ?? 'general',
      title: json['title'],
      description: json['description'],
      progressPercentage: int.tryParse(json['progress_percentage'].toString()),
      hasImage: json['has_image'] == true ||json['has_image'].toString() == 1,
      createdAt: json['created_at'],
    );
  }
  String get typeLabel {
    switch (updateType) {
      case 'planting':
        return 'Planting';

      case 'irrigation':
        return 'Irrigation';

      case 'fertilization':
        return 'Fertilization';

      case 'pest_control':
        return 'Pest Control';

      case 'growth':
        return 'Crop Growth';

      case 'flowering':
        return 'Flowering';

      case 'harvest_preparation':
        return 'Harvest Preparation';

      case 'issue':
        return 'Cultivation Issue';

      case 'status_change':
        return 'Status Update';

      default:
        return 'General Update';
    }
  }
}

class CultivationTimelineModel {
  final int cropId;

  final String cultivationStatus;

  final int? latestProgress;

  final int totalUpdates;
  final int page;
  final int perPage;
  final int totalPages;

  final bool hasMore;

  final List<CultivationUpdateModel> updates;

  const CultivationTimelineModel({
    required this.cropId,
    required this.cultivationStatus,
    this.latestProgress,
    required this.totalUpdates,
    required this.page,
    required this.perPage,
    required this.totalPages,
    required this.hasMore,
    required this.updates,
  });

  factory CultivationTimelineModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return CultivationTimelineModel(
      cropId: int.parse(
        json['crop_id'].toString(),
      ),

      cultivationStatus:
          json['cultivation_status'],

      latestProgress: int.tryParse(
        json['latest_progress'].toString(),
      ),

      totalUpdates: int.parse(
        json['total_updates'].toString(),
      ),

      page: int.parse(
        json['page'].toString(),
      ),

      perPage: int.parse(
        json['per_page'].toString(),
      ),

      totalPages: int.parse(
        json['total_pages'].toString(),
      ),

      hasMore: json['has_more'] == true ||
          json['has_more'].toString() == '1',

      updates: (json['updates'] as List? ?? [])
          .map(
            (update) =>
                CultivationUpdateModel.fromJson(
              Map<String, dynamic>.from(update),
            ),
          )
          .toList(),
    );
  }
}