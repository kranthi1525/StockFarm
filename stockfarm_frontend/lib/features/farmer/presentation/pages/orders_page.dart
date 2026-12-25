
import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/storage/token_storage.dart';

import '../../sales/services/farmer_sales_service.dart';
import '../../sales/presentation/pages/farmer_earnings_page.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  late final FarmerSalesService _salesService;

  @override
  void initState() {
    super.initState();

    _salesService = FarmerSalesService(
      ApiClient(),
      TokenStorage(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FarmerEarningsPage(
      service: _salesService,
    );
  }
}
