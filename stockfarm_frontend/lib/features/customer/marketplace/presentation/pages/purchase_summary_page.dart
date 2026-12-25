import 'package:flutter/material.dart';

import '../../models/purchase_summary_model.dart';
import '../../services/marketplace_service.dart';

import '../widgets/marketplace_image.dart';

import 'dart:async';

import '../../../../../core/network/api_client.dart';
import '../../../../../core/storage/token_storage.dart';

import '../../../orders/models/order_model.dart';
import '../../../orders/models/purchase_agreement_model.dart';

import '../../../orders/services/order_service.dart';

import '../../../orders/presentation/pages/checkout_page.dart';

import '../../../orders/presentation/widgets/purchase_agreement_card.dart';

class PurchaseSummaryPage extends StatefulWidget {
  final PurchaseSummaryModel summary;

  final MarketplaceService service;

  const PurchaseSummaryPage({
    super.key,
    required this.summary,
    required this.service,
  });

  @override
  State<PurchaseSummaryPage> createState() =>
      _PurchaseSummaryPageState();
}

class _PurchaseSummaryPageState extends State<PurchaseSummaryPage> {

  static const Color primaryColor =
      Color(0xFF214D35);

  static const Color backgroundColor =
      Color(0xFFF7F7EE);

  late final OrderService _orderService;

  PurchaseAgreementModel? _agreement;

  bool _isLoadingAgreement = true;

  String? _agreementError;

  String? _idempotencyKey;

  OrderModel? _createdOrder;

  bool _hasUnresolvedRequest = false;

  late PurchaseSummaryModel _summary;

  bool _acceptedConditions = false;
  bool _isChecking = false;

  

  @override
  void initState() {
    super.initState();

    _summary = widget.summary;

    _orderService = OrderService(
      ApiClient(),
      TokenStorage(),
    );

    _loadPurchaseAgreement();
  }

  Future<void> _loadPurchaseAgreement() async {
  if (_hasUnresolvedRequest) return;

  setState(() {
    _isLoadingAgreement = true;
    _agreementError = null;
    _acceptedConditions = false;
    _agreement = null;
  });

  try {
    final agreement =
        await _orderService.getPurchaseAggrement();

    if (!mounted) return;

    setState(() {
      _agreement = agreement;
    });

  } catch (e) {
    if (!mounted) return;

    setState(() {
      _agreementError = e.toString();
    });

  } finally {
    if (mounted) {
      setState(() {
        _isLoadingAgreement = false;
      });
    }
  }
}

Widget _buildPurchaseAgreement() {
  if (_isLoadingAgreement) {
    return const Padding(
      padding: EdgeInsets.all(24),

      child: Center(
        child: CircularProgressIndicator(
          color: Color(0xFF214D35),
        ),
      ),
    );
  }

  if (_agreementError != null ||
      _agreement == null) {
    return Container(
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),

      child: Column(
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.red,
          ),

          const SizedBox(height: 8),

          const Text(
            'Unable to load purchase agreement',
          ),

          const SizedBox(height: 8),

          TextButton(
            onPressed: _loadPurchaseAgreement,

            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  return PurchaseAgreementCard(
    agreement: _agreement!,

    accepted: _acceptedConditions,

    enabled: !_isChecking &&
        !_hasUnresolvedRequest &&
        _createdOrder == null,

    onChanged: (value) {
      setState(() {
        _acceptedConditions = value;
      });
    },
  );
}



  Widget _section({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Text(
            title,
            style: const TextStyle(
              color: primaryColor,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 14),

          ...children,
        ],
      ),
    );
  }

  Widget _information(
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 9,
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.black54,
              ),
            ),
          ),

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

  Future<void> _openCheckout(
  OrderModel order,
) async {
  final result = await Navigator.push<OrderModel>(
    context,

    MaterialPageRoute(
      builder: (_) => CheckoutPage(
        order: order,
        service: _orderService,
      ),
    ),
  );

  if (!mounted) return;

  if (result != null) {
    setState(() {
      _createdOrder = result;
    });
  }

  try {
    final latestOrder =
        await _orderService.getOrder(
      orderId: order.id,
    );

    if (!mounted) return;

    setState(() {
      _createdOrder = latestOrder;
    });

  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Unable to refresh order: $e',
        ),
      ),
    );
  }
}

  Widget _buildCropCard() {
    final listing = _summary.details.listing;

    return Container(
      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          SizedBox(
            width: 90,

            child: ClipRRect(
              borderRadius:
                  BorderRadius.circular(12),

              child: MarketplaceImage(
                imageId: listing.coverImageId,
                service: widget.service,
                height: 90,
              ),
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  listing.displayName,

                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),

                const SizedBox(height: 6),

                Text(listing.farmName),

                const SizedBox(height: 6),

                Text(
                  listing.location,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _continueToCheckout() async {
  if (_isChecking) return;

  // Reopen an existing order instead of
  // creating another reservation.

  if (_createdOrder != null) {
    setState(() => _isChecking = true);

    try {
      await _openCheckout(_createdOrder!);
    } finally {
      if (mounted) {
        setState(() => _isChecking = false);
      }
    }

    return;
  }

  if (!_acceptedConditions ||
      _agreement == null) {
    return;
  }

  setState(() {
    _isChecking = true;
  });

  try {
    // Revalidate listing only before the
    // first order creation attempt.

    if (!_hasUnresolvedRequest) {
      final latestDetails =
          await widget.service.getListing(
        listingId: _summary.listingId,
      );

      if (!mounted) return;

      final updatedSummary = PurchaseSummaryModel(
        details: latestDetails,
        selectedShares: _summary.selectedShares,
      );

      if (!updatedSummary.isValid) {
        setState(() {
          _summary = updatedSummary;
          _acceptedConditions = false;
        });

        throw Exception(
          'Selected shares are no longer available. '
          'Please return and select shares again.',
        );
      }

      final hasChanged =
          updatedSummary.subtotalPaise !=
              _summary.subtotalPaise ||

          updatedSummary.expectedQuantity !=
              _summary.expectedQuantity ||

          updatedSummary
                  .details.listing.expectedHarvestDate !=
              _summary
                  .details.listing.expectedHarvestDate ||

          updatedSummary.details.yieldNotice !=
              _summary.details.yieldNotice;

      setState(() {
        _summary = updatedSummary;
      });

      if (hasChanged) {
        setState(() {
          _acceptedConditions = false;
        });

        throw Exception(
          'Purchase details have changed. '
          'Please review the updated summary.',
        );
      }
    }

    // Generate the key only once for this
    // particular purchase request.

    _idempotencyKey ??=
        _orderService.generateIdempotencyKey();

    setState(() {
      _hasUnresolvedRequest = true;
    });

    final order =
        await _orderService.createOrder(
      listingId: _summary.listingId,

      shares: _summary.selectedShares,

      expectedPricePerSharePaise:
          _summary.pricePerSharePaise,

      idempotencyKey: _idempotencyKey!,

      agreementVersion: _agreement!.version,

      agreementAccepted: _acceptedConditions,
    );

    if (!mounted) return;

    setState(() {
      _createdOrder = order;
      _hasUnresolvedRequest = false;
    });

    await _openCheckout(order);

  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(e.toString()),
      ),
    );

  } finally {
    if (mounted) {
      setState(() {
        _isChecking = false;
      });
    }
  }
}

  Widget _buildPurchaseDetails() {
    final listing = _summary.details.listing;

    return _section(
      title: 'Purchase Details',

      children: [
        _information(
          'Price per share',
          listing.formattedPrice,
        ),

        _information(
          'Selected shares',
          '${_summary.selectedShares}',
        ),

        _information(
          'Harvest allocation',
          '${_summary.ownershipPercentage.toStringAsFixed(1)}%',
        ),

        _information(
          'Estimated produce',
          '${_summary.expectedQuantity.toStringAsFixed(2)} kg',
        ),

        _information(
          'Expected harvest',
          listing.expectedHarvestDate,
        ),

        _information(
          'Purchase deadline (IST)',
          listing.purchaseDeadline,
        ),

        const Divider(height: 28),

        _information(
          'Purchase subtotal',
          _summary.formattedSubtotal,
        ),

        const SizedBox(height: 8),

        const Text(
          'Delivery charges and other applicable '
          'fees are not included in this subtotal.',

          style: TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildConditions() {
    return _section(
      title: 'Harvest Conditions',

      children: [
        Text(
          _summary.details.yieldNotice,
          style: const TextStyle(height: 1.5),
        ),

        const SizedBox(height: 12),

        const Text(
          'The purchase represents a proportional '
          'share of the crop harvest, not a guaranteed '
          'quantity or financial return.',
        ),

        const SizedBox(height: 10),

        CheckboxListTile(
          contentPadding: EdgeInsets.zero,

          controlAffinity:
              ListTileControlAffinity.leading,

          activeColor: primaryColor,

          value: _acceptedConditions,

          onChanged: _isChecking
              ? null
              : (value) {
                  setState(() {
                    _acceptedConditions =
                        value ?? false;
                  });
                },

          title: const Text(
            'I understand the harvest conditions.',

            style: TextStyle(fontSize: 13),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar() {
    return SafeArea(
      child: Container(
        color: Colors.white,

        padding: const EdgeInsets.all(16),

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Purchase Subtotal',
                  ),
                ),

                Text(
                  _summary.formattedSubtotal,

                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            SizedBox(
              width: double.infinity,

              child: ElevatedButton(
                onPressed: !_isChecking &&
                            (
                              _createdOrder != null ||
                              _hasUnresolvedRequest ||
                              (
                                _acceptedConditions &&
                                _agreement != null &&
                                _summary.isValid
                              )
                            )
                        ? _continueToCheckout
                        : null,

                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,

                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                  ),
                ),

                child: _isChecking
                        ? const SizedBox(
                            width: 22,
                            height: 22,

                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _createdOrder != null
                                ? 'View Checkout'
                                : _hasUnresolvedRequest
                                    ? 'Retry Order Request'
                                    : 'Continue to Checkout',
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isChecking,

      child: Scaffold(
        backgroundColor: backgroundColor,

        appBar: AppBar(
          title: const Text('Purchase Summary'),
          backgroundColor: backgroundColor,
        ),

        body: ListView(
          padding: const EdgeInsets.all(16),

          children: [
            _buildCropCard(),

            const SizedBox(height: 16),

            _buildPurchaseDetails(),

            const SizedBox(height: 16),

            if (_hasUnresolvedRequest) ...[
                Container(
                  padding: const EdgeInsets.all(12),

                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4DF),

                    borderRadius:
                        BorderRadius.circular(10),
                  ),

                  child: const Text(
                    'The previous order request has not been '
                    'resolved. Retry using the same request '
                    'before starting another purchase. '
                    'If you leave this page, an unpaid '
                    'reservation may remain until expiry.',
                  ),
                ),

                const SizedBox(height: 12),
              ],

            _buildPurchaseAgreement(),
          ],
        ),

        bottomNavigationBar: _buildBottomBar(),
      ),
    );
  }
}