import 'order_model.dart';

class OrderCultivationUpdate{

   final int id;
  final int cropId;
  final String growthStage;
  final String updateType;
  final String title;
  final String description;
  final int? progressPercentage;
  final String? updateDate;
  final String createdAt;
  final bool hasImage;

  const OrderCultivationUpdate({
    required this.id,
    required this.cropId,
    required this.growthStage,
    required this.updateType,
    required this.title,
    required this.description,
    required this.progressPercentage,
    required this.updateDate,
    required this.createdAt,
    required this.hasImage,
  });

  factory OrderCultivationUpdate.fromJson(
    Map<String, dynamic> json,
  ) {
    return OrderCultivationUpdate(
      id: json['id'] as int,
      cropId: json['crop_id'] as int,
      growthStage: json['growth_stage'] as String,
      updateType: json['update_type'] as String,
      title: json['title'] as String,
      description: json['description'] as String,

      progressPercentage:
          (json['progress_percentage'] as num?)?.toInt(),

      updateDate: json['update_date'] as String?,
      createdAt: json['created_at'] as String,
      hasImage: json['has_image'] as bool,
    );
  }

  String get formattedGrowthStage => growthStage.replaceAll("_", ' ');
  String get formattedUpdateType => updateType.replaceAll('_', ' ');

  String get displayDate => updateDate ?? createdAt.split(' ').first;
}

class OrderTrackingModel {


   final OrderModel order;
  final String cultivationStatus;
  final int? latestProgress;
  final int totalUpdates;
  final List<OrderCultivationUpdate> updates;
  final int currentPage;
  final bool hasMore;

  const OrderTrackingModel({
    required this.order,
    required this.cultivationStatus,
    required this.latestProgress,
    required this.totalUpdates,
    required this.updates,
    required this.currentPage,
    required this.hasMore,
  });

  factory OrderTrackingModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final tracking = json['tracking'];
    final pagination = json['pagination'];

    return OrderTrackingModel(
      order: OrderModel.fromJson(
        Map<String, dynamic>.from(json['order']),
      ),

      cultivationStatus: tracking['cultivation_status'] as String,

      latestProgress: (tracking['latest_progress'] as num?)?.toInt(),

      totalUpdates: tracking['total_updates'] as int,

      updates: (json['updates'] as List).map(
            (item) => OrderCultivationUpdate.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),

      currentPage: pagination['current_page'] as int,

      hasMore: pagination['has_more'] as bool,
    );
  }
}