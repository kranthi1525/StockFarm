class FarmerEarningsModel {
  final int confirmedOrders;
  final int totalCustomers;
  final int cropsWithSales;
  final int totalSharesSold;
  final int grossSalesPaise;
  final int completedOrderValuePaise;
  final int unsettledGrossPaise;
  final int settledAmountPaise;
  final int pendingEarningsPaise;
  final int disasterCompensationPaise;
  final int eligibleEarningsPaise;
  final bool settlementEnabled;
  final String currency;
  final String paymentMode;

  const FarmerEarningsModel({
    required this.confirmedOrders,
    required this.totalCustomers,
    required this.cropsWithSales,
    required this.totalSharesSold,
    required this.grossSalesPaise,
    required this.completedOrderValuePaise,
    required this.unsettledGrossPaise,
    required this.settledAmountPaise,
    this.pendingEarningsPaise = 0,
    this.disasterCompensationPaise = 0,
    this.eligibleEarningsPaise = 0,
    required this.settlementEnabled,
    required this.currency,
    required this.paymentMode,
  });

  factory FarmerEarningsModel.fromJson(Map<String, dynamic> json) {
    int readInt(String key) => int.parse(json[key].toString());
    return FarmerEarningsModel(
      confirmedOrders: readInt('confirmed_orders'),
      totalCustomers: readInt('total_customers'),
      cropsWithSales: readInt('crops_with_sales'),
      totalSharesSold: readInt('total_shares_sold'),
      grossSalesPaise: readInt('gross_sales_paise'),
      completedOrderValuePaise: readInt('completed_order_value_paise'),
      unsettledGrossPaise: readInt('unsettled_gross_paise'),
      settledAmountPaise: readInt('settled_amount_paise'),
      pendingEarningsPaise: readInt('pending_earnings_paise'),
      disasterCompensationPaise: readInt('disaster_compensation_paise'),
      eligibleEarningsPaise: readInt('eligible_earnings_paise'),
      settlementEnabled: json['settlement_enabled'] == true,
      currency: json['currency'] as String,
      paymentMode: json['payment_mode'] as String,
    );
  }

  double get grossSales => grossSalesPaise / 100;
  double get unsettledGross => unsettledGrossPaise / 100;
  double get settledAmount => settledAmountPaise / 100;
  String _money(int paise) => '₹${(paise / 100).toStringAsFixed(2)}';
  String get formattedGrossSales => _money(grossSalesPaise);
  String get formattedCompletedOrderValue => _money(completedOrderValuePaise);
  String get formattedUnsettledGross => _money(unsettledGrossPaise);
  String get formattedSettledAmount => _money(settledAmountPaise);
  String get formattedPendingEarnings => _money(pendingEarningsPaise);
  String get formattedDisasterCompensation => _money(disasterCompensationPaise);
  String get formattedEligibleEarnings => _money(eligibleEarningsPaise);
  bool get isTestMode => paymentMode == 'test';
}
