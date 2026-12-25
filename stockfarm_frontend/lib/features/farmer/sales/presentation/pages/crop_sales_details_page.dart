
import 'package:flutter/material.dart';

import '../../models/crop_sales_model.dart';
import '../../models/sale_order_model.dart';
import '../../services/farmer_sales_service.dart';

import '../../../../../core/network/api_client.dart';

import '../../../../../core/storage/token_storage.dart';

import '../../../../delivery/services/delivery_service.dart';

import 'farmer_delivery_page.dart';



class CropSalesDetailsPage extends StatefulWidget {
  final CropSalesModel crop;
  final FarmerSalesService service;

  const CropSalesDetailsPage({
    super.key,
    required this.crop,
    required this.service,
  });

  @override
  State<CropSalesDetailsPage> createState() =>
      _CropSalesDetailsPageState();
}

class _CropSalesDetailsPageState
    extends State<CropSalesDetailsPage> {

  static const primaryColor = Color(0xFF214D35);
  static const backgroundColor = Color(0xFFF7F7EE);

  final List<SaleOrderModel> _orders = [];

  Map<String, dynamic>? _listing;

  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = false;

  int _currentPage = 1;
  int _totalRecords = 0;

  String? _error;

  final DeliveryService _deliveryService =
    DeliveryService(
      ApiClient(),
      TokenStorage(),
    );

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    if (_isLoadingMore) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await widget.service.getSaleOrders(
        listingId: widget.crop.listingId,
        page: 1,
      );

      if (!mounted) return;

      setState(() {
        _listing = result.listing;

        _orders
          ..clear()
          ..addAll(result.orders);

        _currentPage = result.currentPage;
        _totalRecords = result.totalRecords;
        _hasMore = result.hasMore;
      });
    } catch (e) {
      if (!mounted) return;

      debugPrint('Sale orders error: $e');

      setState(() {
        _error = 'Unable to retrieve sales history';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    if (_isLoading ||
        _isLoadingMore ||
        !_hasMore) {
      return;
    }

    setState(() {
      _isLoadingMore = true;
    });

    try {
      final result = await widget.service.getSaleOrders(
        listingId: widget.crop.listingId,
        page: _currentPage + 1,
      );

      if (!mounted) return;

      final existingIds =
          _orders.map((item) => item.orderId).toSet();

      setState(() {
        _listing = result.listing;

        _orders.addAll(
          result.orders.where(
            (item) => !existingIds.contains(item.orderId),
          ),
        );

        _currentPage = result.currentPage;
        _totalRecords = result.totalRecords;
        _hasMore = result.hasMore;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to load more sales'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
        });
      }
    }
  }

  Widget _buildManageCollectionButton(int orderId) {

  return SizedBox(
    width: double.infinity,

    child: OutlinedButton.icon(

      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF214D35),

        minimumSize: const Size(0, 46),

        side: const BorderSide(
          color: Color(0xFF214D35),
        ),
      ),

      icon: const Icon(
        Icons.local_shipping_outlined,
      ),

      label: const Text(
        'Manage Harvest Collection',
      ),

      onPressed: () async {

        await Navigator.push(
          context,

          MaterialPageRoute(
            builder: (_) => FarmerDeliveryPage(
              orderId: orderId,
              service: _deliveryService,
            ),
          ),
        );
      },
    ),
  );
}

  Widget _info(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 13,
              ),
            ),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCropSummary() {
    final soldShares =
        _listing?['sold_shares'] ??
        widget.crop.soldShares;

    final totalShares =
        _listing?['total_shares'] ??
        widget.crop.totalShares;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),

      decoration: BoxDecoration(
        color: primaryColor,
        borderRadius: BorderRadius.circular(20),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            widget.crop.displayName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            widget.crop.farmName,
            style: const TextStyle(
              color: Colors.white70,
            ),
          ),

          const Divider(
            color: Colors.white24,
            height: 30,
          ),

          const Text(
            'Gross sales at dashboard load',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            widget.crop.formattedGrossSales,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 15),

          Text(
            '$soldShares / $totalShares shares sold',
            style: const TextStyle(
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(SaleOrderModel order) {
    final isPaid = order.paymentStatus == 'paid';

    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 14),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFFDCEAD5),
                child: Icon(
                  Icons.person_outline,
                  color: primaryColor,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      order.customerName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      order.displayDate,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            order.orderNumber,
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 11,
            ),
          ),

          const Divider(height: 24),

          _info(
            'Purchased shares',
            '${order.shares}',
          ),

          _info(
            'Harvest allocation',
            '${order.ownershipPercentage.toStringAsFixed(2)}%',
          ),

          _info(
            'Order amount',
            order.formattedTotalAmount,
          ),

          _info(
            'Estimated quantity',
            '${order.expectedQuantityKg.toStringAsFixed(2)} kg',
          ),

          _info(
            'Actual allocation',
            order.actualQuantityKg == null
                ? 'Awaiting harvest'
                : '${order.actualQuantityKg!.toStringAsFixed(2)} kg',
          ),

          _info(
            'Order status',
            order.orderStatus.replaceAll('_', ' '),
          ),

          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 7,
            ),

            decoration: BoxDecoration(
              color: isPaid
                  ? const Color(0xFFDCEAD5)
                  : Colors.orange.shade50,

              borderRadius: BorderRadius.circular(20),
            ),

            child: Text(
              'Payment: ${order.paymentStatus.replaceAll('_', ' ')}',
              style: TextStyle(
                color: isPaid
                    ? primaryColor
                    : Colors.orange.shade900,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),

          if (order.actualQuantityKg != null &&
              order.actualQuantityKg! > 0 &&
              order.paymentStatus == 'paid' &&
              (order.orderStatus == 'confirmed' ||
              order.orderStatus == 'completed')) ...[

            const SizedBox(height: 16),

            _buildManageCollectionButton(
              order.orderId,
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        backgroundColor: backgroundColor,
        title: const Text('Crop Sales'),

        actions: [
          IconButton(
            onPressed: _isLoading || _isLoadingMore
                ? null
                : _loadOrders,

            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : RefreshIndicator(
              onRefresh: _loadOrders,

              child: ListView.builder(
                physics:
                    const AlwaysScrollableScrollPhysics(),

                padding: const EdgeInsets.all(16),

                itemCount: _orders.length + 2,

                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,

                      children: [
                        _buildCropSummary(),

                        const SizedBox(height: 24),

                        const Text(
                          'Purchase History',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),

                        const SizedBox(height: 6),

                        Text('$_totalRecords purchases'),

                        const SizedBox(height: 16),

                        if (_error != null) ...[
                          Text(_error!),

                          TextButton(
                            onPressed: _loadOrders,
                            child: const Text('Retry'),
                          ),
                        ],

                        if (_orders.isEmpty &&
                            _error == null)
                          const Padding(
                            padding: EdgeInsets.all(25),
                            child: Center(
                              child: Text(
                                'No confirmed purchases yet.',
                              ),
                            ),
                          ),
                      ],
                    );
                  }

                  if (index == _orders.length + 1) {
                    return _hasMore
                        ? TextButton(
                            onPressed: _isLoadingMore
                                ? null
                                : _loadMore,

                            child: Text(
                              _isLoadingMore
                                  ? 'Loading...'
                                  : 'Load More Sales',
                            ),
                          )
                        : const SizedBox(height: 20);
                  }

                  return _buildOrderCard(
                    _orders[index - 1],
                  );
                },
              ),
            ),
    );
  }
}
