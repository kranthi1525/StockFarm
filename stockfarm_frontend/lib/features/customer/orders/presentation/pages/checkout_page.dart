import 'dart:async';

import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../../../../core/network/api_client.dart';
import '../../../../../core/storage/token_storage.dart';

import '../../models/order_model.dart';
import '../../services/order_service.dart';
import '../../services/payment_service.dart';

import 'payment_success_page.dart';

class CheckoutPage extends StatefulWidget {
  final OrderModel order;
  final OrderService service;

  const CheckoutPage({
    super.key,
    required this.order,
    required this.service,
  });

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  static const Color primaryColor = Color(0xFF214D35);
  static const Color backgroundColor = Color(0xFFF7F7EE);
  static const Color lightGreen = Color(0xFFDCEAD5);

  late OrderModel _order;

  late final Razorpay _razorpay;
  late final PaymentService _paymentService;

  Timer? _timer;

  bool _isBusy = false;
  bool _isCheckoutOpen = false;
  bool _isVerifyingPayment = false;
  bool _paymentUncertain = false;
  bool _successPageShown = false;

  String? _paymentMessage;

  bool get _busy =>
      _isBusy ||
      _isCheckoutOpen ||
      _isVerifyingPayment;

  // ==================================================
  // INITIALIZATION
  // ==================================================

  @override
  void initState() {
    super.initState();

    _order = widget.order;

    _paymentService = PaymentService(
      ApiClient(),
      TokenStorage(),
    );

    _razorpay = Razorpay();

    _razorpay.on(
      Razorpay.EVENT_PAYMENT_SUCCESS,
      _handlePaymentSuccess,
    );

    _razorpay.on(
      Razorpay.EVENT_PAYMENT_ERROR,
      _handlePaymentError,
    );

    _razorpay.on(
      Razorpay.EVENT_EXTERNAL_WALLET,
      _handleExternalWallet,
    );

    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        if (mounted && _order.isPendingPayment) {
          setState(() {});
        }
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _razorpay.clear();

    super.dispose();
  }

  // ==================================================
  // COMMON HELPER METHODS
  // ==================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
        ),
      );
  }

  String _formatRemainingTime() {
    final remaining = _order.remainingReservationTime;

    if (remaining.inSeconds <= 0) {
      return '00:00';
    }

    final minutes = remaining.inMinutes
        .toString()
        .padLeft(2, '0');

    final seconds = (remaining.inSeconds % 60)
        .toString()
        .padLeft(2, '0');

    return '$minutes:$seconds';
  }

  // ==================================================
  // REFRESH ORDER
  // ==================================================

  Future<void> _refreshOrder() async {
    if (_busy) return;

    setState(() {
      _isBusy = true;
    });

    try {
      final updatedOrder = await widget.service.getOrder(
        orderId: _order.id,
      );

      if (!mounted) return;

      setState(() {
        _order = updatedOrder;
      });

      if (updatedOrder.isPaid &&
          updatedOrder.reservationStatus == 'converted') {
        await _showPaymentSuccess(updatedOrder);
      }
    } catch (e) {
      _showMessage(
        'Unable to refresh order. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  // ==================================================
  // CANCEL ORDER
  // ==================================================

  Future<void> _cancelOrder() async {
    if (_busy ||
        _paymentUncertain ||
        !_order.canRequestCancellation) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Cancel Order?'),

          content: const Text(
            'Are you sure you want to cancel this order? '
            'Your reserved shares will be released if '
            'no payment has been initiated.',
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Keep Order'),
            ),

            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red.shade700,
              ),

              onPressed: () {
                Navigator.pop(dialogContext, true);
              },

              child: const Text('Cancel Order'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted || _busy) {
      return;
    }

    setState(() {
      _isBusy = true;
    });

    try {
      final cancelledOrder =
          await widget.service.cancelOrder(
        orderId: _order.id,
      );

      if (!mounted) return;

      setState(() {
        _order = cancelledOrder;
        _isBusy = false;
      });

      _showMessage('Order cancelled successfully');

      Navigator.pop(context, cancelledOrder);

    } catch (e) {
      _showMessage(
        'Unable to cancel this order. '
        'Please check its payment status.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  // ==================================================
  // PAYMENT SUCCESS PAGE
  // ==================================================

  Future<void> _showPaymentSuccess(
    OrderModel order,
  ) async {
    if (!mounted ||
        !order.isPaid ||
        order.reservationStatus != 'converted') {
      return;
    }

    setState(() {
      _order = order;
      _paymentUncertain = false;
      _paymentMessage = 'Payment confirmed successfully';
    });

    if (_successPageShown) return;

    _successPageShown = true;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PaymentSuccessPage(
          order: order,
        ),
      ),
    );
  }

  // ==================================================
  // PAYMENT STATUS RECONCILIATION
  // ==================================================

  Future<void> _checkPaymentStatus() async {
    if (_busy) return;

    setState(() {
      _isVerifyingPayment = true;
      _paymentMessage = 'Checking payment status...';
    });

    try {
      final result =
          await _paymentService.checkPaymentStatus(
        orderId: _order.id,
      );

      if (!mounted) return;

      setState(() {
        _order = result.order;

        _paymentMessage = result.message;

        _paymentUncertain =
            !result.isPaid && !result.canRetry;
      });

      if (result.isPaid) {
        await _showPaymentSuccess(result.order);
      } else {
        _showMessage(result.message);
      }

    } catch (e) {
      if (!mounted) return;

      setState(() {
        _paymentUncertain = true;

        _paymentMessage =
            'Unable to confirm payment status. '
            'Please check again before retrying.';
      });

      _showMessage(_paymentMessage!);

    } finally {
      if (mounted) {
        setState(() {
          _isVerifyingPayment = false;
        });
      }
    }
  }

  // ==================================================
  // START RAZORPAY PAYMENT
  // ==================================================

  Future<void> _startPayment() async {
    if (_busy ||
        _paymentUncertain ||
        !_order.canPay) {
      return;
    }

    setState(() {
      _isBusy = true;
      _paymentMessage = 'Initializing payment...';
    });

    try {
      // Check whether a previous payment succeeded.

      final status =
          await _paymentService.checkPaymentStatus(
        orderId: _order.id,
      );

      if (!mounted) return;

      setState(() {
        _order = status.order;
      });

      if (status.isPaid) {
        await _showPaymentSuccess(status.order);
        return;
      }

      if (!status.canRetry) {
        setState(() {
          _paymentUncertain = true;
          _paymentMessage = status.message;
        });

        _showMessage(status.message);

        return;
      }

      // Create or reuse the Razorpay gateway order.

      final payment =
          await _paymentService.createPayment(
        orderId: _order.id,
      );

      if (!mounted) return;

      // Only test mode is allowed.

      if (!payment.isTestMode) {
        throw Exception(
          'Only Razorpay test payments are permitted',
        );
      }

      // Validate the payment details.

      if (payment.orderId != _order.id ||
          payment.amount != _order.payableAmountPaise ||
          payment.currency != _order.currency ||
          payment.razorpayOrderId.isEmpty) {
        throw Exception(
          'Payment details mismatch',
        );
      }

      // Recheck the reservation timer.

      if (!_order.canPay) {
        setState(() {
          _paymentUncertain = true;

          _paymentMessage =
              'Reservation expired. '
              'Please check payment status.';
        });

        _showMessage(_paymentMessage!);

        return;
      }

      // Razorpay checkout configuration.

      final options = <String, dynamic>{
        'key': payment.keyId,

        'amount': payment.amount,

        'currency': payment.currency,

        'name': 'StockFarm',

        'description':
            '${_order.shares} harvest shares - '
            '${_order.displayName}',

        'order_id': payment.razorpayOrderId,

        'theme': {
          'color': '#214D35',
        },

        'retry': {
          'enabled': true,
          'max_count': 2,
        },
      };

      setState(() {
        _isCheckoutOpen = true;
        _isBusy = false;
        _paymentMessage = 'Payment checkout opened';
      });

      _razorpay.open(options);

    } catch (e) {
      if (!mounted) return;

      debugPrint('Checkout initialization failed: $e');

      setState(() {
        _isCheckoutOpen = false;
        _paymentUncertain = true;

        _paymentMessage =
            'Unable to initialize checkout. '
            'Check payment status before retrying.';
      });

      _showMessage(_paymentMessage!);

    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  // ==================================================
  // RAZORPAY SUCCESS CALLBACK
  // ==================================================

  Future<void> _handlePaymentSuccess(
    PaymentSuccessResponse response,
  ) async {
    if (!mounted || _isVerifyingPayment) return;

    setState(() {
      _isCheckoutOpen = false;
      _isBusy = false;
      _isVerifyingPayment = true;
      _paymentUncertain = true;

      _paymentMessage =
          'Verifying your payment...';
    });

    bool needsReconciliation = false;

    try {
      final gatewayOrderId = response.orderId;

      final gatewayPaymentId = response.paymentId;

      final signature = response.signature;

      if (gatewayOrderId == null ||
          gatewayPaymentId == null ||
          signature == null) {
        throw Exception(
          'Incomplete payment response',
        );
      }

      final verifiedOrder =
          await _paymentService.verifyPayment(
        orderId: _order.id,
        razorpayOrderId: gatewayOrderId,
        razorpayPaymentId: gatewayPaymentId,
        razorpaySignature: signature,
      );

      if (!mounted) return;

      if (!verifiedOrder.isPaid ||
          verifiedOrder.reservationStatus !=
              'converted') {
        throw Exception(
          'Payment confirmation pending',
        );
      }

      await _showPaymentSuccess(verifiedOrder);

    } catch (e) {
      needsReconciliation = true;

      if (mounted) {
        setState(() {
          _paymentMessage =
              'Payment verification pending. '
              'Checking payment status...';
        });
      }

    } finally {
      if (mounted) {
        setState(() {
          _isVerifyingPayment = false;
        });
      }
    }

    if (mounted && needsReconciliation) {
      await _checkPaymentStatus();
    }
  }

  // ==================================================
  // RAZORPAY FAILURE CALLBACK
  // ==================================================

  Future<void> _handlePaymentError(
    PaymentFailureResponse response,
  ) async {
    if (!mounted) return;

    setState(() {
      _isCheckoutOpen = false;
      _isBusy = false;
      _paymentUncertain = true;

      _paymentMessage =
          'Payment interrupted or unsuccessful. '
          'Checking payment status...';
    });

    await _checkPaymentStatus();
  }

  // ==================================================
  // EXTERNAL WALLET CALLBACK
  // ==================================================

  Future<void> _handleExternalWallet(
    ExternalWalletResponse response,
  ) async {
    if (!mounted) return;

    setState(() {
      _isCheckoutOpen = false;
      _isBusy = false;
      _paymentUncertain = true;

      _paymentMessage =
          'External wallet selected. '
          'Checking payment status...';
    });

    await _checkPaymentStatus();
  }

  // ==================================================
  // REUSABLE UI COMPONENTS
  // ==================================================

  Widget _card({
    required Widget child,
  }) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),

        border: Border.all(
          color: Colors.grey.shade200,
        ),
      ),

      child: child,
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,

      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: primaryColor,
      ),
    );
  }

  Widget _information(
    String label,
    String value, {
    Color? valueColor,
    bool highlighted = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 8,
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Expanded(
            child: Text(
              label,

              style: const TextStyle(
                fontSize: 14,
                color: Colors.black54,
              ),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,

              style: TextStyle(
                fontSize: highlighted ? 17 : 14,

                fontWeight: highlighted
                    ? FontWeight.bold
                    : FontWeight.w600,

                color: valueColor ?? Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================================================
  // RESERVATION STATUS CARD
  // ==================================================

  Widget _buildReservationStatus() {
    final bool paid = _order.isPaid;

    final bool expired =
        _order.isPendingPayment &&
        _order.isReservationExpired;

    final bool cancelled = _order.isCancelled;

    Color cardColor;
    Color textColor;
    IconData icon;
    String title;
    String description;

    if (paid) {
      cardColor = lightGreen;
      textColor = primaryColor;
      icon = Icons.check_circle_outline;

      title = 'Payment confirmed';

      description =
          'Your harvest shares have been purchased.';

    } else if (cancelled) {
      cardColor = Colors.red.shade50;
      textColor = Colors.red.shade700;
      icon = Icons.cancel_outlined;

      title = 'Order cancelled';

      description =
          'This order is no longer active.';

    } else if (_paymentUncertain) {
      cardColor = Colors.orange.shade50;
      textColor = Colors.orange.shade900;
      icon = Icons.pending_outlined;

      title = 'Payment verification pending';

      description =
          'Check payment status before attempting '
          'another payment.';

    } else if (expired || _order.isExpired) {
      cardColor = Colors.red.shade50;
      textColor = Colors.red.shade700;
      icon = Icons.timer_off_outlined;

      title = 'Reservation time expired';

      description =
          'New payment attempts are disabled. '
          'Check payment status for existing attempts.';

    } else if (_order.isReserved) {
      cardColor = Colors.orange.shade50;
      textColor = Colors.orange.shade900;
      icon = Icons.access_time_rounded;

      title = 'Shares reserved';

      description =
          'Complete your payment before the timer ends.';

    } else {
      cardColor = Colors.grey.shade200;
      textColor = Colors.black87;
      icon = Icons.info_outline;

      title = _order.statusLabel;

      description =
          'Check the latest status of your order.';
    }

    return Container(
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Icon(
            icon,
            color: textColor,
            size: 28,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  title,

                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  description,

                  style: TextStyle(
                    fontSize: 13,
                    color: textColor,
                  ),
                ),
              ],
            ),
          ),

          if (!paid &&
              !expired &&
              !cancelled &&
              !_order.isExpired &&
              _order.isPendingPayment &&
              _order.isReserved &&
              !_paymentUncertain) ...[
            const SizedBox(width: 8),

            Text(
              _formatRemainingTime(),

              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==================================================
  // ORDER INFORMATION CARD
  // ==================================================

  Widget _buildOrderInformation() {
    return _card(
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          _sectionTitle('Order Information'),

          const SizedBox(height: 16),

          Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              Container(
                width: 64,
                height: 64,

                decoration: BoxDecoration(
                  color: lightGreen,

                  borderRadius:
                      BorderRadius.circular(12),
                ),

                child: const Icon(
                  Icons.grass_rounded,
                  size: 34,
                  color: primaryColor,
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      _order.displayName,

                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      _order.farmName,

                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      _order.location,

                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const Divider(height: 30),

          _information(
            'Order number',
            _order.orderNumber,
          ),

          _information(
            'Selected shares',
            '${_order.shares} / '
            '${_order.totalSharesSnapshot}',
          ),

          _information(
            'Price per share',
            _order.formattedPricePerShare,
          ),

          _information(
            'Harvest allocation',
            '${_order.ownershipPercentage.toStringAsFixed(2)}%',
          ),

          _information(
            'Estimated quantity',
            '${_order.expectedQuantityKg.toStringAsFixed(2)} kg',
          ),

          _information(
            'Expected harvest',
            _order.expectedHarvestDate.toString(),
          ),

          _information(
            'Order status',
            _order.statusLabel,
            valueColor: primaryColor,
          ),
        ],
      ),
    );
  }

  // ==================================================
  // PAYMENT SUMMARY CARD
  // ==================================================

  Widget _buildPaymentSummary() {
    return _card(
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          _sectionTitle('Payment Summary'),

          const SizedBox(height: 12),

          _information(
            'Price per share',
            _order.formattedPricePerShare,
          ),

          _information(
            'Number of shares',
            '${_order.shares}',
          ),

          _information(
            'Crop share subtotal',
            _order.formattedTotalAmount,
          ),

          _information(
            'Platform fee (${_order.platformFeeBps / 100}%)',
            _order.formattedPlatformFee,
          ),

          const Divider(height: 24),

          _information(
            'Total payable',
            _order.formattedPayableAmount,
            highlighted: true,
            valueColor: primaryColor,
          ),

          const SizedBox(height: 8),

          _information(
            'Payment status',
            _order.isPaid ? 'Paid' : 'Pending',

            valueColor: _order.isPaid
                ? primaryColor
                : Colors.orange.shade800,
          ),

          const SizedBox(height: 8),

          const Text(
            'Payments are currently processed in test mode. '
            'No real money will be deducted.',

            style: TextStyle(
              fontSize: 12,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  // ==================================================
  // PAYMENT MESSAGE CARD
  // ==================================================

  Widget _buildPaymentStatusCard() {
    if (_paymentMessage == null &&
        !_isVerifyingPayment) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: _paymentUncertain
            ? Colors.orange.shade50
            : lightGreen,

        borderRadius: BorderRadius.circular(12),
      ),

      child: Row(
        children: [
          if (_isVerifyingPayment)
            const SizedBox(
              width: 22,
              height: 22,

              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: primaryColor,
              ),
            )
          else
            Icon(
              _order.isPaid
                  ? Icons.check_circle
                  : Icons.info_outline,

              color: _paymentUncertain
                  ? Colors.orange.shade900
                  : primaryColor,
            ),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              _paymentMessage ??
                  'Verifying payment...',

              style: const TextStyle(
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================================================
  // PURCHASE AGREEMENT NOTICE
  // ==================================================

  Widget _buildAgreementNotice() {
    return Container(
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: lightGreen,
        borderRadius: BorderRadius.circular(12),
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          const Icon(
            Icons.verified_user_outlined,
            color: primaryColor,
            size: 24,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                const Text(
                  'Purchase Agreement Accepted',

                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  'Agreement version: '
                  '${_order.agreementVersion}',

                  style: const TextStyle(
                    fontSize: 12,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Your final harvest quantity depends '
                  'on the actual verified crop yield. '
                  'Estimated quantities are not guaranteed.',

                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================================================
  // BOTTOM PAYMENT BAR
  // ==================================================

  Widget _buildBottomBar() {
    final bool canStartPayment =
        !_busy &&
        !_paymentUncertain &&
        _order.canPay;

    return SafeArea(
      top: false,

      child: Container(
        padding: const EdgeInsets.fromLTRB(
          20, 16, 20, 12,
        ),

        decoration: BoxDecoration(
          color: Colors.white,

          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 12,
              offset: const Offset(0, -4),
            ),
          ],
        ),

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            Row(
              children: [
                const Text(
                  'Total amount',

                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.black54,
                  ),
                ),

                const Spacer(),

                Text(
                  _order.formattedPayableAmount,

                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            if (_order.isPaid ||
                _order.isCancelled)

              SizedBox(
                width: double.infinity,

                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: primaryColor,

                    minimumSize:
                        const Size(0, 52),

                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(12),
                    ),
                  ),

                  onPressed: _busy
                      ? null
                      : () {
                          Navigator.pop(
                            context,
                            _order,
                          );
                        },

                  child: const Text('Done'),
                ),
              )

            else ...[
              SizedBox(
                width: double.infinity,

                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: primaryColor,

                    minimumSize:
                        const Size(0, 52),

                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(12),
                    ),
                  ),

                  onPressed: canStartPayment
                      ? _startPayment
                      : null,

                  child: _busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,

                          child:
                              CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisAlignment:
                              MainAxisAlignment.center,

                          children: [
                            const Icon(
                              Icons.lock_outline,
                              size: 18,
                            ),

                            const SizedBox(width: 8),

                            Text(
                              _paymentUncertain
                                  ? 'Verification Pending'
                                  : !_order.canPay
                                      ? 'Payment Unavailable'
                                      : 'Pay ${_order.formattedPayableAmount}',

                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight:
                                    FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                ),
              ),

              const SizedBox(height: 5),

              TextButton.icon(
                onPressed: _busy
                    ? null
                    : _checkPaymentStatus,

                icon: const Icon(
                  Icons.refresh_rounded,
                  size: 19,
                ),

                label: const Text(
                  'Check Payment Status',
                ),

                style: TextButton.styleFrom(
                  foregroundColor: primaryColor,
                ),
              ),

              const Text(
                'Secure test payment powered by Razorpay',

                textAlign: TextAlign.center,

                style: TextStyle(
                  fontSize: 11,
                  color: Colors.black54,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ==================================================
  // MAIN BUILD METHOD
  // ==================================================

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,

      child: Scaffold(
        backgroundColor: backgroundColor,

        appBar: AppBar(
          backgroundColor: backgroundColor,
          elevation: 0,

          title: const Text(
            'Checkout',

            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),

          actions: [
            IconButton(
              tooltip: 'Refresh order',

              onPressed: _busy
                  ? null
                  : _refreshOrder,

              icon: const Icon(
                Icons.refresh_rounded,
                color: primaryColor,
              ),
            ),

            if (_order.canRequestCancellation)
              PopupMenuButton<String>(
                enabled:
                    !_busy && !_paymentUncertain,

                onSelected: (value) {
                  if (value == 'cancel') {
                    _cancelOrder();
                  }
                },

                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'cancel',

                    child: Row(
                      children: [
                        Icon(
                          Icons.cancel_outlined,
                          color: Colors.red,
                          size: 20,
                        ),

                        SizedBox(width: 10),

                        Text(
                          'Cancel Order',

                          style: TextStyle(
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),

        body: SafeArea(
          bottom: false,

          child: RefreshIndicator(
            color: primaryColor,
            onRefresh: _refreshOrder,

            child: ListView(
              physics:
                  const AlwaysScrollableScrollPhysics(),

              padding: const EdgeInsets.all(16),

              children: [
                _buildReservationStatus(),

                const SizedBox(height: 16),

                _buildOrderInformation(),

                const SizedBox(height: 16),

                _buildPaymentSummary(),

                if (_paymentMessage != null ||
                    _isVerifyingPayment) ...[
                  const SizedBox(height: 16),

                  _buildPaymentStatusCard(),
                ],

                const SizedBox(height: 16),

                _buildAgreementNotice(),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),

        bottomNavigationBar: _buildBottomBar(),
      ),
    );
  }
}
