
import 'package:flutter/material.dart';

import '../../models/order_model.dart';
import '../../models/order_tracking_model.dart';
import '../../services/order_service.dart';

import '../widgets/cultivation_update_card.dart';

import 'checkout_page.dart';

import '../../../../../core/network/api_client.dart';
import 'package:stockfarm/core/constants/api_constants.dart';
import '../../../../../core/storage/token_storage.dart';

import '../../../../delivery/services/delivery_service.dart';

import 'customer_delivery_page.dart';

class OrderDetailsPage extends StatefulWidget {
  final OrderModel order;
  final OrderService service;

  const OrderDetailsPage({
    super.key,
    required this.order,
    required this.service,
  });

  @override
  State<OrderDetailsPage> createState() =>
      _OrderDetailsPageState();
}

class _OrderDetailsPageState extends State<OrderDetailsPage> {

  static const primaryColor = Color(0xFF214D35);
  static const backgroundColor = Color(0xFFF7F7EE);

  late OrderModel _order;

  OrderTrackingModel? _tracking;

  final List<OrderCultivationUpdate> _updates = [];

  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = false;

  int _currentPage = 1;

  String? _error;
  Future<Map<String, dynamic>?>? _refundFuture;

  final DeliveryService _deliveryService =
    DeliveryService(
      ApiClient(),
      TokenStorage(),
    );

  bool get _canTrack =>
      _order.reservationStatus == 'converted' &&
      [
        'confirmed',
        'completed',
        'crop_failed',
      ].contains(_order.orderStatus);

  @override
  void initState() {
    super.initState();

    _order = widget.order;

    _loadDetails();
  }

  Future<void> _loadDetails() async {
    if (_isLoadingMore) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final order = await widget.service.getOrder(
        orderId: _order.id,
      );

      if (!mounted) return;

      

      setState(() {
        _order = order;
        _tracking = null;
        _updates.clear();
        _hasMore = false;
        _currentPage = 1;
      });

      if (_order.isCropFailed) {
        _refundFuture = _getRefund();
      }

      if (_canTrack) {
        final tracking =
            await widget.service.getOrderUpdates(
          orderId: _order.id,
          page: 1,
        );

        if (!mounted) return;

        setState(() {
          _order = tracking.order;
          _tracking = tracking;

          _updates
            ..clear()
            ..addAll(tracking.updates);

          _currentPage = tracking.currentPage;
          _hasMore = tracking.hasMore;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<Map<String, dynamic>?> _getRefund() async {

  final token = await TokenStorage().getToken();

  if (token == null || token.isEmpty) {
    throw Exception('Please login again');
  }

  final response = await ApiClient().get(
    '${ApiConstants.getRefund}?order_id=${_order.id}',
    token: token,
  );

  final data = response['data'];

  if (data == null) return null;

  return Map<String, dynamic>.from(data);
}


Widget _buildRefundCard() {

  return FutureBuilder<Map<String, dynamic>?>(
    future: _refundFuture,

    builder: (context, snapshot) {

      if (snapshot.connectionState ==
          ConnectionState.waiting) {

        return const Center(
          child: CircularProgressIndicator(),
        );
      }

      if (snapshot.hasError) {

        return TextButton(
          onPressed: () {
            setState(() {
              _refundFuture = _getRefund();
            });
          },

          child: const Text(
            'Unable to load refund. Retry',
          ),
        );
      }

      final refund = snapshot.data;

      if (refund == null) {
        return const Text(
          'Refund details are not available yet.',
        );
      }

      String amount(dynamic value) {

        final paise =
            double.tryParse(value.toString()) ?? 0;

        return '₹${(paise / 100).toStringAsFixed(2)}';
      }

      final status =
          refund['refund_status'].toString();

      final processed = status == 'processed';

      final color = processed
          ? Colors.green.shade800
          : Colors.orange.shade800;

      return Container(

        width: double.infinity,

        padding: const EdgeInsets.all(18),

        decoration: BoxDecoration(
          color: Colors.white,

          borderRadius: BorderRadius.circular(16),

          border: Border.all(
            color: Colors.grey.shade300,
          ),
        ),

        child: Column(

          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [

            const Text(
              'Crop Failure & Refund',

              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              refund['review_remarks']?.toString()
                  ?? 'Verified crop failure.',
            ),

            const Divider(height: 28),

            _refundRow(
              'Original purchase',
              amount(refund['original_amount_paise']),
            ),

            _refundRow(
              'Farmer compensation',
              amount(refund['compensation_paise']),
            ),

            const Divider(height: 24),

            const Text('Refund amount'),

            const SizedBox(height: 8),

            Text(
              amount(refund['refund_amount_paise']),

              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.bold,
                color: Color(0xFF214D35),
              ),
            ),

            const SizedBox(height: 14),

            Container(

              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 8,
              ),

              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(8),
              ),

              child: Text(
                status.toUpperCase(),

                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            if (refund['gateway_refund_id'] != null) ...[

              const SizedBox(height: 12),

              Text(
                'Refund reference: '
                '${refund['gateway_refund_id']}',

                style: const TextStyle(fontSize: 12),
              ),
            ],

            const SizedBox(height: 14),

            Text(
              processed

                  ? 'Refund processed by the payment '
                    'gateway to your original payment source.'

                  : 'Your approved refund is awaiting '
                    'processing or gateway confirmation.',

              style: const TextStyle(
                color: Colors.black54,
                fontSize: 13,
              ),
            ),

            TextButton.icon(

              onPressed: () {
                setState(() {
                  _refundFuture = _getRefund();
                });
              },

              icon: const Icon(Icons.refresh),

              label: const Text('Refresh Refund Status'),
            ),
          ],
        ),
      );
    },
  );
}


Widget _refundRow(
  String label,
  String value,
) {

  return Padding(

    padding: const EdgeInsets.symmetric(
      vertical: 8,
    ),

    child: Row(
      children: [

        Expanded(
          child: Text(label),
        ),

        Text(
          value,

          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}
  Widget _buildDeliveryButton() {
  return Container(
    width: double.infinity,

    padding: const EdgeInsets.all(16),

    decoration: BoxDecoration(
      color: Colors.white,

      borderRadius: BorderRadius.circular(16),
    ),

    child: Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        const Row(
          children: [
            Icon(
              Icons.local_shipping_outlined,

              color: Color(0xFF214D35),
            ),

            SizedBox(width: 10),

            Expanded(
              child: Text(
                'Harvest Collection',

                style: TextStyle(
                  color: Color(0xFF214D35),
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        Text(
          _order.isCompleted
              ? 'View your completed collection details.'
              : 'Choose free farm pickup or arrange '
                'home delivery for your allocated produce.',

          style: const TextStyle(
            fontSize: 13,
            color: Colors.black54,
          ),
        ),

        const SizedBox(height: 16),

        SizedBox(
          width: double.infinity,

          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor:
                  const Color(0xFF214D35),

              minimumSize: const Size(0, 48),

              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(10),
              ),
            ),

            onPressed: () async {

              await Navigator.push(
                context,

                MaterialPageRoute(
                  builder: (_) =>
                      CustomerDeliveryPage(
                    orderId: _order.id,

                    service: _deliveryService,
                  ),
                ),
              );

              if (!mounted) return;

              await _loadDetails();
            },

            child: Text(
              _order.isCompleted
                  ? 'View Collection Details'
                  : 'Manage Harvest Collection',
            ),
          ),
        ),
      ],
    ),
  );
}


Widget _buildActualHarvestCard(OrderModel order) {

  if (
    order.actualQuantityKg == null ||
    !order.isPaid ||
    !(order.isConfirmed || order.isCompleted)
  ) {
    return const SizedBox.shrink();
  }

  final difference =
      order.actualQuantityKg! -
      order.expectedQuantityKg;

  return Container(
    width: double.infinity,

    padding: const EdgeInsets.all(18),

    decoration: BoxDecoration(
      color: const Color(0xFFE5EDDE),

      borderRadius: BorderRadius.circular(16),

      border: Border.all(
        color: const Color(0xFF214D35)
            .withOpacity(0.2),
      ),
    ),

    child: Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        const Row(
          children: [
            Icon(
              Icons.verified,
              color: Color(0xFF214D35),
            ),

            SizedBox(width: 8),

            Text(
              'Harvest Verified',

              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF214D35),
              ),
            ),
          ],
        ),

        const SizedBox(height: 18),

        const Text(
          'Your Actual Harvest Allocation',

          style: TextStyle(
            color: Colors.black54,
          ),
        ),

        const SizedBox(height: 5),

        Text(
          '${order.actualQuantityKg!.toStringAsFixed(3)} kg',

          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: Color(0xFF214D35),
          ),
        ),

        const Divider(),

        Row(
          mainAxisAlignment:
              MainAxisAlignment.spaceBetween,

          children: [
            const Text('Estimated Quantity'),

            Text(
              '${order.expectedQuantityKg.toStringAsFixed(3)} kg',
            ),
          ],
        ),

        const SizedBox(height: 12),

        Row(
          mainAxisAlignment:
              MainAxisAlignment.spaceBetween,

          children: [
            const Text('Quantity Difference'),

            Text(
              '${difference >= 0 ? '+' : ''}'
              '${difference.toStringAsFixed(3)} kg',

              style: TextStyle(
                fontWeight: FontWeight.bold,

                color: difference >= 0
                    ? Colors.green.shade800
                    : Colors.orange.shade900,
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        Text(
          order.isCompleted
              ? 'Your harvest order has been completed.'
              : 'Your allocation is based on the independently '
                'verified harvest. Delivery updates will be '
                'available once dispatch is arranged.',

          style: const TextStyle(
            fontSize: 13,
            color: Colors.black54,
          ),
        ),
      ],
    ),
  );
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
      final result =
          await widget.service.getOrderUpdates(
        orderId: _order.id,
        page: _currentPage + 1,
      );

      if (!mounted) return;

      final existingIds =
          _updates.map((item) => item.id).toSet();

      setState(() {
        _order = result.order;
        _tracking = result;

        _updates.addAll(
          result.updates.where(
            (item) => !existingIds.contains(item.id),
          ),
        );

        _currentPage = result.currentPage;
        _hasMore = result.hasMore;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to load more updates'),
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

  Future<void> _openCheckout() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CheckoutPage(
          order: _order,
          service: widget.service,
        ),
      ),
    );

    if (mounted) {
      await _loadDetails();
    }
  }

  Widget _card(List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      margin: const EdgeInsets.only(bottom: 16),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _title(String value) {
    return Text(
      value,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: primaryColor,
      ),
    );
  }

  Widget _info(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.black54,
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

  Widget _buildOrderInformation() {
    return _card([
      _title(_order.displayName),

      const SizedBox(height: 6),

      Text(_order.farmName),

      Text(
        _order.location,
        style: const TextStyle(
          color: Colors.black54,
          fontSize: 12,
        ),
      ),

      const Divider(height: 28),

      _info('Order number', _order.orderNumber),

      _info('Order status', _order.statusLabel),

      _info(
        'Payment status',
        _order.paymentStatus.replaceAll('_', ' '),
      ),

      _info(
        'Purchased shares',
        '${_order.shares} / ${_order.totalSharesSnapshot}',
      ),

      _info(
        'Harvest allocation',
        '${_order.ownershipPercentage.toStringAsFixed(2)}%',
      ),

      _info(
        'Price per share',
        _order.formattedPricePerShare,
      ),

      _info(
        'Total amount',
        _order.formattedTotalAmount,
      ),

      _info(
        'Estimated quantity',
        '${_order.expectedQuantityKg.toStringAsFixed(2)} kg',
      ),

      _info(
        'Actual allocation',
        _order.actualQuantityKg == null
            ? 'Awaiting harvest'
            : '${_order.actualQuantityKg!.toStringAsFixed(2)} kg',
      ),

      _info(
        'Expected harvest',
        _order.expectedHarvestDate.toString(),
      ),

      _info(
        'Agreement version',
        _order.agreementVersion,
      ),
    ]);
  }

  Widget _buildProgress() {
    final progress = _tracking?.latestProgress;

    return _card([
      _title('Cultivation Progress'),

      const SizedBox(height: 12),

      _info(
        'Current status',
        _order.cultivationStatus.replaceAll('_', ' '),
      ),

      if (progress != null) ...[
        _info('Reported progress', '$progress%'),

        const SizedBox(height: 8),

        LinearProgressIndicator(
          value: (progress / 100)
              .clamp(0.0, 1.0)
              .toDouble(),
          minHeight: 8,
          color: primaryColor,
          backgroundColor: const Color(0xFFDCEAD5),
          borderRadius: BorderRadius.circular(10),
        ),
      ] else
        const Text(
          'Progress percentage has not been reported yet.',
        ),

      const SizedBox(height: 12),

      Text(
        '${_tracking?.totalUpdates ?? 0} cultivation updates',
        style: const TextStyle(
          color: Colors.black54,
          fontSize: 12,
        ),
      ),

      const SizedBox(height: 5),

      const Text(
        'Progress is reported by the farmer.',
        style: TextStyle(
          color: Colors.black54,
          fontSize: 12,
        ),
      ),
    ]);
  }

  Widget _buildNotice() {
    return Container(
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: const Color(0xFFDCEAD5),
        borderRadius: BorderRadius.circular(12),
      ),

      child: const Text(
        'The estimated harvest quantity is not guaranteed. '
        'Your final allocation will be calculated using '
        'the actual verified crop yield.',
        style: TextStyle(
          color: primaryColor,
          height: 1.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        title: const Text('Order Details'),
        backgroundColor: backgroundColor,

        actions: [
          IconButton(
            onPressed: _isLoading || _isLoadingMore
                ? null
                : _loadDetails,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : RefreshIndicator(
              onRefresh: _loadDetails,

              child: ListView(
                physics:
                    const AlwaysScrollableScrollPhysics(),

                padding: const EdgeInsets.all(16),

                children: [
                  if (_error != null)
                    _card([
                      const Text(
                        'Unable to load complete order details.',
                      ),

                      TextButton(
                        onPressed: _loadDetails,
                        child: const Text('Retry'),
                      ),
                    ]),

                    if (_order.actualQuantityKg != null &&
                      _order.isPaid &&
                      (_order.isConfirmed || _order.isCompleted)) ...[

                    _buildActualHarvestCard(_order),

                    const SizedBox(height: 16),

                    if (_order.actualQuantityKg! > 0) ...[

                      _buildDeliveryButton(),

                      const SizedBox(height: 16),
                    ],
                  ],

                  if (_order.isCropFailed) ...[

                  _buildRefundCard(),

                  const SizedBox(height: 16),
                ],

                  _buildOrderInformation(),

                  if (_order.isPendingPayment)
                    Padding(
                      padding: const EdgeInsets.only(
                        bottom: 16,
                      ),
                      child: FilledButton(
                        onPressed: _openCheckout,
                        style: FilledButton.styleFrom(
                          backgroundColor: primaryColor,
                        ),
                        child: const Text(
                          'View Checkout / Payment Status',
                        ),
                      ),
                    ),

                  if (_canTrack && _tracking != null) ...[
                    _buildProgress(),

                    _title('Cultivation Timeline'),

                    const SizedBox(height: 16),

                    if (_updates.isEmpty)
                      _card([
                        const Text(
                          'No cultivation updates have '
                          'been published yet.',
                        ),
                      ]),

                    ..._updates.map(
                      (update) => CultivationUpdateCard(
                        key: ValueKey(update.id),
                        orderId: _order.id,
                        update: update,
                        service: widget.service,
                      ),
                    ),



                    if (_hasMore)
                      TextButton(
                        onPressed: _isLoadingMore
                            ? null
                            : _loadMore,

                        child: Text(
                          _isLoadingMore
                              ? 'Loading...'
                              : 'Load More Updates',
                        ),
                      ),
                  ],

                  

                  _buildNotice(),

                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }
}
