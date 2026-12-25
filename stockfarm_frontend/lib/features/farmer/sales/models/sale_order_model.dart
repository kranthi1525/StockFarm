class SaleOrderModel {
  final int orderId;
  final String orderNumber;
  final String customerName;

  final int shares;
  final int totalSharesSnapshot;

  final int pricePerSharePaise;
  final int totalAmountPaise;

  final double expectedQuantityKg;
  final double? actualQuantityKg;

  final String orderStatus;
  final String paymentStatus;

  final String? confirmedAt;
  final String createdAt;

  const SaleOrderModel({
    required this.orderId,
    required this.orderNumber,
    required this.customerName,
    required this.shares,
    required this.totalSharesSnapshot,
    required this.pricePerSharePaise,
    required this.totalAmountPaise,
    required this.expectedQuantityKg,
    required this.actualQuantityKg,
    required this.orderStatus,
    required this.paymentStatus,
    required this.confirmedAt,
    required this.createdAt,
  });

  factory SaleOrderModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return SaleOrderModel(
      orderId: (json['order_id'] as num).toInt(),

      orderNumber: json['order_number'] as String,

      customerName: json['customer_name'] as String,

      shares: (json['shares'] as num).toInt(),

      totalSharesSnapshot:
          (json['total_shares_snapshot'] as num).toInt(),

      pricePerSharePaise:
          (json['price_per_share_paise'] as num).toInt(),

      totalAmountPaise:
          (json['total_amount_paise'] as num).toInt(),

      expectedQuantityKg:
          (json['expected_quantity_kg'] as num).toDouble(),

      actualQuantityKg:
          (json['actual_quantity_kg'] as num?)?.toDouble(),

      orderStatus: json['order_status'] as String,

      paymentStatus: json['payment_status'] as String,

      confirmedAt: json['confirmed_at'] as String?,

      createdAt: json['created_at'] as String,
    );
  }

  double get totalAmount => totalAmountPaise / 100;

  double get ownershipPercentage =>
      totalSharesSnapshot == 0
          ? 0
          : shares / totalSharesSnapshot * 100;

  String get formattedTotalAmount =>
      '₹${totalAmount.toStringAsFixed(2)}';

  String get displayDate =>
      (confirmedAt ?? createdAt).split(' ').first;
}


class SaleOrdersPageModel {
  final Map<String, dynamic> listing;
  final List<SaleOrderModel> orders;
  final int currentPage;
  final int totalRecords;
  final bool hasMore;

  const SaleOrdersPageModel({
    required this.listing,
    required this.orders,
    required this.currentPage,
    required this.totalRecords,
    required this.hasMore,
  });

  factory SaleOrdersPageModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final pagination = json['pagination'];

    return SaleOrdersPageModel(
      listing: Map<String, dynamic>.from(
        json['listing'],
      ),

      orders: (json['orders'] as List)
          .map(
            (item) => SaleOrderModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),

      currentPage:
          (pagination['current_page'] as num).toInt(),

      totalRecords:
          (pagination['total_records'] as num).toInt(),

      hasMore: pagination['has_more'] as bool,
    );
  }
}