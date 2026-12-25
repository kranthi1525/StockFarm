import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';

import '../orders/services/order_service.dart';

import '../orders/presentation/pages/customer_orders_page.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() =>
      _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  late final OrderService _orderService;

  @override
  void initState() {
    super.initState();

    _orderService = OrderService(
      ApiClient(),
      TokenStorage(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CustomerOrdersPage(
      service: _orderService,
    );
  }
}