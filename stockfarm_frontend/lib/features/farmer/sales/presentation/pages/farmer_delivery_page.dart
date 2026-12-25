
import 'package:flutter/material.dart';

import '../../../../delivery/models/delivery_model.dart';
import '../../../../delivery/services/delivery_service.dart';
import 'package:flutter/services.dart';
class FarmerDeliveryPage extends StatefulWidget {
  final int orderId;
  final DeliveryService service;

  const FarmerDeliveryPage({
    super.key,
    required this.orderId,
    required this.service,
  });

  @override
  State<FarmerDeliveryPage> createState() =>
      _FarmerDeliveryPageState();
}

class _FarmerDeliveryPageState
    extends State<FarmerDeliveryPage> {

  static const primaryColor = Color(0xFF214D35);
  static const backgroundColor = Color(0xFFF7F7EE);
  static const lightGreen = Color(0xFFE5EDDE);

  final _quotationFormKey = GlobalKey<FormState>();
  final _dispatchFormKey = GlobalKey<FormState>();

  final _distanceController = TextEditingController();
  final _chargeController = TextEditingController();
  final _remarksController = TextEditingController();
  final _trackingController = TextEditingController();
  final _otpController = TextEditingController();

  DeliveryDetailsModel? _details;

  TimeOfDay? _pickupTime;

  bool _loading = true;
  bool _submitting = false;

  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDelivery();
  }

  @override
  void dispose() {
    _otpController.dispose();
    _distanceController.dispose();
    _chargeController.dispose();
    _remarksController.dispose();
    _trackingController.dispose();

    super.dispose();
  }

  Future<void> _loadDelivery() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await widget.service.getDelivery(
        orderId: widget.orderId,
      );

      if (!mounted) return;

      final delivery = result.delivery;

      _distanceController.text =
          delivery?.deliveryDistanceKm?.toString() ?? '';

      _chargeController.text =
          delivery?.deliveryCharge?.toStringAsFixed(2) ?? '';

      _remarksController.text =
          delivery?.quotationRemarks ?? '';

      _trackingController.text =
          delivery?.trackingReference ?? '';

      setState(() {
        _details = result;
        _pickupTime = null;
      });

    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
      });

    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }


  Future<void> _verifyOtp() async {

  final otp = _otpController.text.trim();

  if (!RegExp(r'^[0-9]{6}$').hasMatch(otp)) {

    _showMessage('Enter a valid six-digit OTP');

    return;
  }

  await _runAction(

    title: 'Complete Customer Order',

    message: 'Confirm that the customer received '
        'the complete allocated produce and any '
        'applicable transportation charges were settled.',

    successMessage: 'Order completed successfully.',

    action: () async {

      await widget.service.verifyOtp(
        orderId: widget.orderId,
        otp: otp,
      );

      if (mounted) {
        _otpController.clear();
      }
    },
  );
}

Widget _buildOtpVerification() {

  return _card([

    _title('Verify Customer Handover'),

    const SizedBox(height: 12),

    const Text(
      'Ask the customer for the collection OTP '
      'only after successful handover.',
    ),

    const SizedBox(height: 16),

    TextField(
      controller: _otpController,

      enabled: !_submitting,

      keyboardType: TextInputType.number,

      maxLength: 6,

      obscureText: true,

      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
      ],

      decoration: InputDecoration(
        labelText: 'Customer OTP',

        counterText: '',

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    ),

    const SizedBox(height: 16),

    _button(
      'Verify OTP & Complete Order',
      _verifyOtp,
    ),

    const SizedBox(height: 12),

    _notice(
      'Successful OTP verification will permanently '
      'complete this customer order.',
    ),
  ]);
}



  Future<void> _runAction({
    required String title,
    required String message,
    required String successMessage,
    required Future<void> Function() action,
  }) async {

    if (_submitting) return;

    final confirmed = await showDialog<bool>(
      context: context,

      builder: (context) => AlertDialog(
        title: Text(title),

        content: Text(message),

        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(context, false),

            child: const Text('Cancel'),
          ),

          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: primaryColor,
            ),

            onPressed: () =>
                Navigator.pop(context, true),

            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true ||
        !mounted ||
        _submitting) {
      return;
    }

    setState(() {
      _submitting = true;
    });

    try {

      await action();

      if (!mounted) return;

      _showMessage(successMessage);

      await _loadDelivery();

    } catch (e) {

      _showMessage(e.toString());

      // Refresh authoritative backend status.
      await _loadDelivery();

    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  // Convert a decimal rupee string into integer paise.
  int? _parsePaise(String value) {
    final text = value.trim();

    if (!RegExp(
      r'^\d{1,8}(\.\d{1,2})?$',
    ).hasMatch(text)) {
      return null;
    }

    final parts = text.split('.');

    final rupees = int.parse(parts[0]);

    final fraction = parts.length == 2
        ? int.parse(parts[1].padRight(2, '0'))
        : 0;

    final amount = rupees * 100 + fraction;

    return amount > 0 ? amount : null;
  }

  Future<void> _submitQuotation() async {

    if (_details?.canSubmitQuotation != true) {
      return;
    }

    if (!(_quotationFormKey.currentState
            ?.validate() ?? false)) {
      return;
    }

    final amount = _parsePaise(
      _chargeController.text,
    )!;

    final distance = double.parse(
      _distanceController.text.trim(),
    );

    final remarks = _remarksController.text.trim();

    await _runAction(
      title: 'Submit Quotation',

      message:
          'Submit transportation charges of '
          '₹${(amount / 100).toStringAsFixed(2)} '
          'to the customer?',

      successMessage:
          'Transportation quotation submitted.',

      action: () => widget.service.submitQuotation(
        orderId: widget.orderId,
        deliveryChargePaise: amount,
        deliveryDistanceKm: distance,
        quotationRemarks: remarks,
      ),
    );
  }

  Future<void> _selectPickupTime() async {

    final selected = await showTimePicker(
      context: context,

      initialTime: _pickupTime ??
          const TimeOfDay(hour: 10, minute: 0),
    );

    if (selected != null && mounted) {
      setState(() {
        _pickupTime = selected;
      });
    }
  }

  Future<void> _confirmPickup() async {

    final date = _details
        ?.delivery
        ?.preferredPickupDate;

    if (_details?.canConfirmPickup != true ||
        date == null) {
      return;
    }

    if (_pickupTime == null) {
      _showMessage('Please select pickup time.');
      return;
    }

    final hour = _pickupTime!.hour
        .toString()
        .padLeft(2, '0');

    final minute = _pickupTime!.minute
        .toString()
        .padLeft(2, '0');

    final schedule = '$date $hour:$minute:00';

    await _runAction(
      title: 'Confirm Pickup Schedule',

      message:
          'Confirm customer pickup on '
          '$date at $hour:$minute IST?',

      successMessage:
          'Pickup schedule confirmed.',

      action: () => widget.service.confirmPickup(
        orderId: widget.orderId,
        scheduledPickupAt: schedule,
      ),
    );
  }

  Future<void> _markReady() async {

    if (_details?.canMarkReady != true) {
      return;
    }

    await _runAction(
      title: 'Ready for Pickup',

      message:
          'Confirm that the complete allocated '
          'produce is prepared for customer pickup.',

      successMessage:
          'Produce marked ready for pickup.',

      action: () => widget.service.markPickupReady(
        orderId: widget.orderId,
      ),
    );
  }

  Future<void> _dispatch() async {

    if (_details?.canDispatch != true) {
      return;
    }

    if (!(_dispatchFormKey.currentState
            ?.validate() ?? false)) {
      return;
    }

    final reference =
        _trackingController.text.trim();

    await _runAction(
      title: 'Confirm Dispatch',

      message:
          'Confirm that the allocated produce '
          'has been handed to the transportation '
          'provider for delivery.',

      successMessage:
          'Produce dispatched successfully.',

      action: () => widget.service.dispatchDelivery(
        orderId: widget.orderId,
        trackingReference: reference,
      ),
    );
  }

  String _formatIst(String? value) {

    if (value == null) return '-';

    final utc = DateTime.tryParse(
      '${value.replaceFirst(' ', 'T')}Z',
    );

    if (utc == null) return value;

    final ist = utc.toUtc().add(
      const Duration(hours: 5, minutes: 30),
    );

    String pad(int number) =>
        number.toString().padLeft(2, '0');

    return '${pad(ist.day)}/${pad(ist.month)}/'
        '${ist.year} '
        '${pad(ist.hour)}:${pad(ist.minute)} IST';
  }

  Widget _card(List<Widget> children) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(16),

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
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: primaryColor,
      ),
    );
  }

  Widget _info(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 8,
      ),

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

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              value,

              textAlign: TextAlign.end,

              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _notice(String message) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: lightGreen,
        borderRadius: BorderRadius.circular(10),
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Icon(
            Icons.info_outline,
            color: primaryColor,
            size: 20,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              message,

              style: const TextStyle(
                color: primaryColor,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _button(
    String text,
    VoidCallback action,
  ) {
    return SizedBox(
      width: double.infinity,

      child: FilledButton(
        onPressed: _submitting ? null : action,

        style: FilledButton.styleFrom(
          backgroundColor: primaryColor,

          minimumSize: const Size(0, 48),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),

        child: _submitting
            ? const SizedBox(
                height: 20,
                width: 20,

                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              )
            : Text(text),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
    int maxLines = 1,
    int? maxLength,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),

      child: TextFormField(
        controller: controller,

        enabled: !_submitting,

        keyboardType: keyboardType,

        maxLines: maxLines,
        maxLength: maxLength,

        validator: validator,

        decoration: InputDecoration(
          labelText: label,
          counterText: '',

          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
          ),

          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),

            borderSide: const BorderSide(
              color: primaryColor,
              width: 2,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHarvestSummary() {
    final details = _details!;

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: lightGreen,
        borderRadius: BorderRadius.circular(16),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            'Customer Harvest Allocation',

            style: TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            details.actualQuantityKg == null
                ? 'Not allocated'
                : '${details.actualQuantityKg!
                    .toStringAsFixed(3)} kg',

            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            details.displayName,

            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            details.farmName,

            style: const TextStyle(fontSize: 13),
          ),

          const Divider(height: 24),

          Text(
            'Order: ${details.orderNumber}',

            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildCollectionDetails() {
    final delivery = _details!.delivery!;

    return _card([
      _title(delivery.methodLabel),

      const SizedBox(height: 14),

      _notice(delivery.statusLabel),

      const SizedBox(height: 12),

      _info(
        'Transportation charge',
        delivery.formattedDeliveryCharge,
      ),

      if (delivery.isPickup) ...[

        _info(
          'Preferred pickup date',
          delivery.preferredPickupDate ?? '-',
        ),

        if (delivery.scheduledPickupAt != null)
          _info(
            'Confirmed schedule',
            _formatIst(delivery.scheduledPickupAt),
          ),

        const Divider(height: 24),

        _title('Pickup Location'),

        const SizedBox(height: 10),

        Text(_details!.farmName),

        const SizedBox(height: 6),

        Text(_details!.farmLocation),

      ] else ...[

        const Divider(height: 24),

        _title('Customer Delivery Address'),

        const SizedBox(height: 10),

        Text(
          delivery.recipientName ?? '-',

          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 6),

        Text(delivery.fullAddress),

        const SizedBox(height: 6),

        Text(delivery.recipientPhone ?? '-'),

        if (delivery.deliveryDistanceKm != null)
          _info(
            'Estimated distance',

            '${delivery.deliveryDistanceKm!
                .toStringAsFixed(2)} km',
          ),

        if (delivery.quotationRemarks != null)
          _info(
            'Quotation remarks',
            delivery.quotationRemarks!,
          ),

        if (delivery.trackingReference != null)
          _info(
            'Transportation reference',
            delivery.trackingReference!,
          ),
      ],
    ]);
  }

  Widget _buildQuotationForm() {
    return _card([
      _title('Transportation Quotation'),

      const SizedBox(height: 8),

      const Text(
        'Enter the actual transportation quotation '
        'for this customer allocation.',

        style: TextStyle(
          color: Colors.black54,
          fontSize: 13,
        ),
      ),

      const SizedBox(height: 18),

      Form(
        key: _quotationFormKey,

        child: Column(
          children: [
            _field(
              controller: _distanceController,
              label: 'Distance (km)',

              keyboardType:
                  const TextInputType.numberWithOptions(
                decimal: true,
              ),

              validator: (value) {
                final text = value?.trim() ?? '';

                if (!RegExp(
                  r'^\d{1,8}(\.\d{1,2})?$',
                ).hasMatch(text)) {
                  return 'Enter a valid distance';
                }

                final distance = double.tryParse(text);

                if (distance == null ||
                    distance <= 0 ||
                    distance > 99999999) {
                  return 'Enter a valid distance';
                }

                return null;
              },
            ),

            _field(
              controller: _chargeController,
              label: 'Delivery charge (₹)',

              keyboardType:
                  const TextInputType.numberWithOptions(
                decimal: true,
              ),

              validator: (value) {
                if (_parsePaise(value ?? '') == null) {
                  return 'Enter a valid positive amount';
                }

                return null;
              },
            ),

            _field(
              controller: _remarksController,
              label: 'Transportation remarks',
              maxLines: 3,
              maxLength: 1000,

              validator: (value) {
                if ((value?.trim().length ?? 0) < 5) {
                  return 'Enter transportation details';
                }

                return null;
              },
            ),
          ],
        ),
      ),

      _notice(
        'The customer pays transportation charges '
        'separately. Do not dispatch until payment '
        'has been verified.',
      ),

      const SizedBox(height: 16),

      _button(
        _details!.delivery!.isQuotationReceived
            ? 'Update Quotation'
            : 'Submit Quotation',

        _submitQuotation,
      ),
    ]);
  }

  Widget _buildPickupSchedule() {
    return _card([
      _title('Confirm Pickup Schedule'),

      const SizedBox(height: 14),

      _info(
        'Requested date',

        _details!.delivery!
            .preferredPickupDate ?? '-',
      ),

      const SizedBox(height: 10),

      OutlinedButton.icon(
        onPressed: _submitting
            ? null
            : _selectPickupTime,

        icon: const Icon(Icons.access_time),

        label: Text(
          _pickupTime == null
              ? 'Select Pickup Time (IST)'
              : '${_pickupTime!.format(context)} IST',
        ),
      ),

      const SizedBox(height: 16),

      _button(
        'Confirm Schedule',
        _confirmPickup,
      ),
    ]);
  }

  Widget _buildReadySection() {
    return _card([
      _title('Prepare Customer Produce'),

      const SizedBox(height: 12),

      Text(
        'Prepare the complete '
        '${_details!.actualQuantityKg!
            .toStringAsFixed(3)} kg '
        'allocation for customer collection.',
      ),

      const SizedBox(height: 16),

      _button(
        'Mark Ready for Pickup',
        _markReady,
      ),
    ]);
  }

  Widget _buildDispatchForm() {
    return _card([
      _title('Dispatch Produce'),

      const SizedBox(height: 16),

      Form(
        key: _dispatchFormKey,

        child: _field(
          controller: _trackingController,

          label: 'Vehicle / Consignment Reference',

          maxLength: 150,

          validator: (value) {
            if ((value?.trim().length ?? 0) < 3) {
              return 'Enter transportation reference';
            }

            return null;
          },
        ),
      ),

      _notice(
        'Confirm dispatch only after the produce '
        'has been handed to the transport provider.',
      ),

      const SizedBox(height: 16),

      _button(
        'Confirm Dispatch',
        _dispatch,
      ),
    ]);
  }

  Widget _buildActions() {
    final details = _details!;
    final delivery = details.delivery!;

    if (details.canSubmitQuotation) {
      return _buildQuotationForm();
    }

    if (details.canConfirmPickup) {
      return _buildPickupSchedule();
    }

    if (details.canMarkReady) {
      return _buildReadySection();
    }

    if (details.canDispatch) {
      return _buildDispatchForm();
    }

    if (delivery.isAwaitingPayment) {
      return _notice(
        'The customer accepted the quotation. '
        'Waiting for transportation payment.',
      );
    }

   if (delivery.isReadyForPickup ||
    delivery.isDispatched) {

  return _buildOtpVerification();
}

    if (delivery.isCompleted) {
      return _notice(
        'Customer collection has been completed.',
      );
    }

    if (delivery.isDisputed) {
      return _notice(
        'This collection is under review. '
        'Further actions are restricted.',
      );
    }

    return _notice(
      'No further actions are available currently.',
    );
  }

  Widget _buildContent() {

    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(
          color: primaryColor,
        ),
      );
    }

    if (_error != null || _details == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
              ),

              const SizedBox(height: 14),

              Text(
                _error ?? 'Unable to load collection.',

                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 14),

              OutlinedButton(
                onPressed: _loadDelivery,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: primaryColor,

      onRefresh: () async {
        if (!_submitting) {
          await _loadDelivery();
        }
      },

      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),

        padding: const EdgeInsets.all(16),

        children: [
          _buildHarvestSummary(),

          const SizedBox(height: 18),

          if (_details!.delivery == null)

            _notice(
                'The customer will pay the agreed transportation '
                'charges directly to the delivery person at delivery.',
              )
          else ...[

            _buildCollectionDetails(),

            const SizedBox(height: 18),

            _buildActions(),
          ],

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_submitting,

      child: Scaffold(
        backgroundColor: backgroundColor,

        appBar: AppBar(
          backgroundColor: backgroundColor,

          surfaceTintColor: Colors.transparent,

          title: const Text('Manage Collection'),

          actions: [
            IconButton(
              onPressed: _loading || _submitting
                  ? null
                  : _loadDelivery,

              icon: const Icon(Icons.refresh),
            ),
          ],
        ),

        body: _buildContent(),
      ),
    );
  }
}
