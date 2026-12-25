import 'order_model.dart';

class OrderHistoryItem {
  final OrderModel order;
  final int? cultivationProgress;

  const OrderHistoryItem({
    required this.order,
    this.cultivationProgress,
  });

  factory OrderHistoryItem.fromJson(
    Map<String, dynamic> json,
  ) {
    return OrderHistoryItem(
      order: OrderModel.fromJson(json),
      cultivationProgress:
          (json['cultivation_progress'] as num?)?.toInt(),
    );
  }
}

class OrderHistoryModel {
  final List<OrderHistoryItem> orders;
  final int currentPage;
  final int totalRecords;
  final int totalPages;
  final bool hasMore;

  const OrderHistoryModel({
    required this.orders,
    required this.currentPage,
    required this.totalRecords,
    required this.totalPages,
    required this.hasMore,
  });

  factory OrderHistoryModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final pagination = json['pagination'];

    return OrderHistoryModel(
      orders: (json['orders'] as List)
          .map(
            (item) => OrderHistoryItem.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),

      currentPage: pagination['current_page'] as int,
      totalRecords: pagination['total_records'] as int,
      totalPages: pagination['total_pages'] as int,
      hasMore: pagination['has_more'] as bool,
    );
  }
}