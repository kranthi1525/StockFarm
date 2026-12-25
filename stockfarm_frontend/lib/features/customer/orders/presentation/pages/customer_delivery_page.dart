
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../delivery/models/delivery_model.dart';
import '../../../../delivery/services/delivery_service.dart';

class CustomerDeliveryPage extends StatefulWidget {
  final int orderId;
  final DeliveryService service;

  const CustomerDeliveryPage({
    super.key,
    required this.orderId,
    required this.service,
  });

  @override
  State<CustomerDeliveryPage> createState() =>
      _CustomerDeliveryPageState();
}

class _CustomerDeliveryPageState
    extends State<CustomerDeliveryPage> {

  static const primaryColor = Color(0xFF214D35);
  static const backgroundColor = Color(0xFFF7F7EE);
  static const lightGreen = Color(0xFFE5EDDE);

  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _villageController = TextEditingController();
  final _districtController = TextEditingController();
  final _stateController = TextEditingController();
  final _pincodeController = TextEditingController();

  DeliveryDetailsModel? _details;

  bool _loading = true;
  bool _submitting = false;
  bool _editing = false;

  String? _error;

  String _selectedMethod = 'pickup';

  DateTime? _pickupDate;

  String? _deliveryOtp;

  DateTime? _otpExpiresAt;

  @override
  void initState() {
    super.initState();
    _loadDelivery();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _villageController.dispose();
    _districtController.dispose();
    _stateController.dispose();
    _pincodeController.dispose();

    super.dispose();
  }

  String _formatDate(DateTime date) {
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  void _populateForm(DeliveryModel? delivery) {
    _selectedMethod =
        delivery?.fulfilmentMethod ?? 'pickup';

    _nameController.text =
        delivery?.recipientName ?? '';

    _phoneController.text =
        delivery?.recipientPhone ?? '';

    _addressController.text =
        delivery?.addressLine ?? '';

    _villageController.text =
        delivery?.village ?? '';

    _districtController.text =
        delivery?.district ?? '';

    _stateController.text =
        delivery?.state ?? '';

    _pincodeController.text =
        delivery?.pincode ?? '';

    _pickupDate = DateTime.tryParse(
      delivery?.preferredPickupDate ?? '',
    );
  }

  Future<void> _generateOtp() async {

  if (_submitting) return;

  setState(() {
    _submitting = true;
  });

  try {

    final otp = await widget.service.generateOtp(
      orderId: widget.orderId,
    );

    if (!mounted) return;

    setState(() {

      _deliveryOtp = otp;

      _otpExpiresAt = DateTime.now().add(
        const Duration(minutes: 10),
      );
    });

  } catch (e) {

    _showMessage(e.toString());

  } finally {

    if (mounted) {
      setState(() {
        _submitting = false;
      });
    }
  }
}


Widget _buildOtpCard() {

  final active = _deliveryOtp != null &&
      _otpExpiresAt != null &&
      DateTime.now().isBefore(_otpExpiresAt!);

  return _card([

    _sectionTitle('Handover Verification'),

    const SizedBox(height: 12),

    const Text(
      'Check the quantity and condition of your '
      'produce before sharing the OTP.',
    ),

    if (_details!.delivery!.isHomeDelivery) ...[

      const SizedBox(height: 12),

      _informationRow(
        'Pay delivery person',
        _details!.delivery!.formattedDeliveryCharge,
      ),
    ],

    const SizedBox(height: 16),

    if (active) ...[

      Container(
        width: double.infinity,

        padding: const EdgeInsets.all(20),

        decoration: BoxDecoration(
          color: lightGreen,
          borderRadius: BorderRadius.circular(12),
        ),

        child: Column(
          children: [

            const Text('Your collection OTP'),

            const SizedBox(height: 10),

            Text(
              _deliveryOtp!,

              style: const TextStyle(
                fontSize: 36,
                letterSpacing: 8,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Expires at '
              '${TimeOfDay.fromDateTime(
                _otpExpiresAt!,
              ).format(context)}',
            ),
          ],
        ),
      ),

      const SizedBox(height: 10),

      TextButton(
        onPressed: _loadDelivery,
        child: const Text('Refresh Status'),
      ),

    ] else

      _primaryButton(
        text: 'Generate Collection OTP',
        onPressed: _generateOtp,
      ),

    const SizedBox(height: 12),

    _notice(
      'Share this OTP only after receiving your '
      'complete allocated produce. For home delivery, '
      'settle the agreed transportation charge directly '
      'with the delivery person.',
    ),
  ]);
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

      _populateForm(result.delivery);

      setState(() {
        _details = result;

        _editing =
            result.delivery == null &&
            result.canSelectFulfilment;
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

  Future<void> _selectPickupDate() async {
    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final lastDate = today.add(
      const Duration(days: 365),
    );

    final existing = _pickupDate;

    final initialDate = existing != null &&
            !existing.isBefore(today) &&
            !existing.isAfter(lastDate)
        ? existing
        : today;

    final selected = await showDatePicker(
      context: context,

      initialDate: initialDate,
      firstDate: today,
      lastDate: lastDate,

      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme:
                const ColorScheme.light(
              primary: primaryColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (selected != null && mounted) {
      setState(() {
        _pickupDate = selected;
      });
    }
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String buttonText,
  }) async {

    final result = await showDialog<bool>(
      context: context,

      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Cancel'),
            ),

            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: primaryColor,
              ),

              onPressed: () {
                Navigator.pop(context, true);
              },

              child: Text(buttonText),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  Future<void> _submitSelection() async {
    if (_submitting ||
        _details?.canSelectFulfilment != true) {
      return;
    }

    if (_selectedMethod == 'pickup') {
      if (_pickupDate == null) {
        _showMessage(
          'Please select your preferred pickup date.',
        );
        return;
      }

      final now = DateTime.now();

      final today = DateTime(
        now.year,
        now.month,
        now.day,
      );

      if (_pickupDate!.isBefore(today)) {
        _showMessage(
          'Please select a valid pickup date.',
        );
        return;
      }

    } else {
      if (!(_formKey.currentState?.validate() ??
          false)) {
        return;
      }
    }

    final confirmed = await _confirm(
      title: _selectedMethod == 'pickup'
          ? 'Request Farm Pickup'
          : 'Request Home Delivery',

      message: _selectedMethod == 'pickup'
          ? 'You will collect your allocated produce '
              'from the farm. The farmer will confirm '
              'your pickup schedule.'
          : 'The farmer will provide a transportation '
              'quotation. Delivery charges are separate '
              'from your original crop payment.',

      buttonText: 'Confirm',
    );

    if (!confirmed || !mounted || _submitting) {
      return;
    }

    setState(() {
      _submitting = true;
    });

    try {
      if (_selectedMethod == 'pickup') {

        await widget.service.selectPickup(
          orderId: widget.orderId,

          preferredPickupDate:
              _formatDate(_pickupDate!),
        );

      } else {

        await widget.service.selectHomeDelivery(
          orderId: widget.orderId,

          recipientName:
              _nameController.text.trim(),

          recipientPhone:
              _phoneController.text.trim(),

          addressLine:
              _addressController.text.trim(),

          village:
              _villageController.text.trim(),

          district:
              _districtController.text.trim(),

          state:
              _stateController.text.trim(),

          pincode:
              _pincodeController.text.trim(),
        );
      }

      if (!mounted) return;

      _showMessage(
        'Collection request submitted successfully.',
      );

      await _loadDelivery();

    } catch (e) {
      _showMessage(e.toString());

    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  Future<void> _acceptQuotation() async {
    final delivery = _details?.delivery;

    if (_submitting ||
        _details?.canAcceptQuotation != true ||
        delivery == null ||
        delivery.deliveryChargePaise == null) {
      return;
    }

    final confirmed = await _confirm(
      title: 'Accept Transportation Quotation',

      message:
          'You agree to pay '
          '${delivery.formattedDeliveryCharge} '
          'as transportation charges, separately '
          'from your crop payment.',

      buttonText: 'Accept',
    );

    if (!confirmed || !mounted || _submitting) {
      return;
    }

    setState(() {
      _submitting = true;
    });

    try {

      await widget.service.acceptQuotation(
        orderId: widget.orderId,

        expectedChargePaise:
            delivery.deliveryChargePaise!,

        quotationVersion:
            delivery.quotationVersion,
      );

      if (!mounted) return;

      _showMessage(
        'Quotation accepted successfully.',
      );

      await _loadDelivery();

    } catch (e) {

      _showMessage(e.toString());

      // Reload in case the quotation was revised.
      await _loadDelivery();

    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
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
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: children,
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,

      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: primaryColor,
      ),
    );
  }

  Widget _informationRow(
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 7,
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
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _primaryButton({
    required String text,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: double.infinity,

      child: FilledButton(
        onPressed:
            _submitting ? null : onPressed,

        style: FilledButton.styleFrom(
          backgroundColor: primaryColor,

          minimumSize: const Size(0, 50),

          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(10),
          ),
        ),

        child: _submitting
            ? const SizedBox(
                width: 22,
                height: 22,

                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              )
            : Text(text),
      ),
    );
  }

  Widget _notice(
    String message, {
    IconData icon = Icons.info_outline,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),

      decoration: BoxDecoration(
        color: lightGreen,
        borderRadius: BorderRadius.circular(10),
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Icon(
            icon,
            color: primaryColor,
            size: 20,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              message,

              style: const TextStyle(
                fontSize: 13,
                color: primaryColor,
              ),
            ),
          ),
        ],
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
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          const Row(
            children: [
              Icon(
                Icons.agriculture,
                color: primaryColor,
              ),

              SizedBox(width: 8),

              Expanded(
                child: Text(
                  'Harvest Allocation',

                  style: TextStyle(
                    color: primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            details.actualQuantityKg == null
                ? 'Not yet allocated'
                : '${details.actualQuantityKg!
                    .toStringAsFixed(3)} kg',

            style: const TextStyle(
              color: primaryColor,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            details.displayName,

            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            details.farmName,

            style: const TextStyle(
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _methodOption({
    required String method,
    required String title,
    required String description,
    required String charge,
    required IconData icon,
  }) {
    final selected = _selectedMethod == method;

    return InkWell(
      borderRadius: BorderRadius.circular(14),

      onTap: _submitting
          ? null
          : () {
              setState(() {
                _selectedMethod = method;
              });
            },

      child: Container(
        padding: const EdgeInsets.all(16),

        decoration: BoxDecoration(
          color: Colors.white,

          borderRadius:
              BorderRadius.circular(14),

          border: Border.all(
            color: selected
                ? primaryColor
                : Colors.grey.shade300,

            width: selected ? 2 : 1,
          ),
        ),

        child: Row(
          children: [
            Icon(
              icon,
              color: primaryColor,
              size: 30,
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [
                  Text(
                    title,

                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    description,

                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    charge,

                    style: const TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,

              color: primaryColor,
            ),
          ],
        ),
      ),
    );
  }

String _formatPickupIst(String value) {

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

  Widget _buildPickupForm() {
    return _card([
      _sectionTitle('Pickup Information'),

      const SizedBox(height: 14),

      Text(
        _details!.farmName,

        style: const TextStyle(
          fontWeight: FontWeight.w600,
        ),
      ),

      const SizedBox(height: 6),

      Text(
        _details!.farmLocation,

        style: const TextStyle(
          color: Colors.black54,
        ),
      ),

      const Divider(height: 28),

      const Text('Preferred pickup date'),

      const SizedBox(height: 10),

      InkWell(
        onTap: _submitting
            ? null
            : _selectPickupDate,

        child: Container(
          padding: const EdgeInsets.all(14),

          decoration: BoxDecoration(
            border: Border.all(
              color: Colors.grey.shade400,
            ),

            borderRadius:
                BorderRadius.circular(10),
          ),

          child: Row(
            children: [
              const Icon(
                Icons.calendar_month_outlined,
                color: primaryColor,
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Text(
                  _pickupDate == null
                      ? 'Select pickup date'
                      : _formatDate(_pickupDate!),
                ),
              ),

              const Icon(
                Icons.keyboard_arrow_down,
              ),
            ],
          ),
        ),
      ),

      const SizedBox(height: 16),

      _notice(
        'Your pickup request must be confirmed '
        'by the farmer before you visit the farm.',
      ),
    ]);
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String? Function(String?) validator,

    TextInputType? keyboardType,

    List<TextInputFormatter>? inputFormatters,

    int maxLines = 1,
    int? maxLength,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),

      child: TextFormField(
        controller: controller,

        enabled: !_submitting,

        keyboardType: keyboardType,

        inputFormatters: inputFormatters,

        maxLines: maxLines,
        maxLength: maxLength,

        validator: validator,

        decoration: InputDecoration(
          labelText: label,
          alignLabelWithHint: maxLines > 1,

          counterText: '',

          border: OutlineInputBorder(
            borderRadius:
                BorderRadius.circular(10),
          ),

          focusedBorder: OutlineInputBorder(
            borderRadius:
                BorderRadius.circular(10),

            borderSide: const BorderSide(
              color: primaryColor,
              width: 2,
            ),
          ),
        ),
      ),
    );
  }

  String? _validateText(
    String? value,
    String label,
    int minimum,
  ) {
    if (value == null ||
        value.trim().length < minimum) {
      return 'Enter a valid $label';
    }

    return null;
  }

  Widget _buildAddressForm() {
    return _card([
      _sectionTitle('Delivery Address'),

      const SizedBox(height: 18),

      Form(
        key: _formKey,

        child: Column(
          children: [
            _field(
              controller: _nameController,
              label: 'Recipient name',
              maxLength: 150,

              validator: (value) =>
                  _validateText(
                    value,
                    'recipient name',
                    2,
                  ),
            ),

            _field(
              controller: _phoneController,
              label: 'Mobile number',
              keyboardType: TextInputType.phone,
              maxLength: 10,

              inputFormatters: [
                FilteringTextInputFormatter
                    .digitsOnly,
              ],

              validator: (value) {
                if (!RegExp(
                  r'^[6-9][0-9]{9}$',
                ).hasMatch(value?.trim() ?? '')) {
                  return 'Enter a valid mobile number';
                }

                return null;
              },
            ),

            _field(
              controller: _addressController,
              label: 'House number, street, landmark',
              maxLines: 3,
              maxLength: 1000,

              validator: (value) =>
                  _validateText(
                    value,
                    'address',
                    5,
                  ),
            ),

            _field(
              controller: _villageController,
              label: 'Village / City',
              maxLength: 100,

              validator: (value) =>
                  _validateText(
                    value,
                    'village or city',
                    2,
                  ),
            ),

            _field(
              controller: _districtController,
              label: 'District',
              maxLength: 100,

              validator: (value) =>
                  _validateText(
                    value,
                    'district',
                    2,
                  ),
            ),

            _field(
              controller: _stateController,
              label: 'State',
              maxLength: 100,

              validator: (value) =>
                  _validateText(
                    value,
                    'state',
                    2,
                  ),
            ),

            _field(
              controller: _pincodeController,
              label: 'PIN code',
              keyboardType: TextInputType.number,
              maxLength: 6,

              inputFormatters: [
                FilteringTextInputFormatter
                    .digitsOnly,
              ],

              validator: (value) {
                if (!RegExp(
                  r'^[1-9][0-9]{5}$',
                ).hasMatch(value?.trim() ?? '')) {
                  return 'Enter a valid PIN code';
                }

                return null;
              },
            ),
          ],
        ),
      ),

      _notice(
        'Transportation charges will be quoted '
        'by the farmer based on your delivery '
        'location and allocated harvest weight.',
      ),
    ]);
  }

  Widget _buildSelection() {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        _sectionTitle('Choose Collection Method'),

        const SizedBox(height: 14),

        _methodOption(
          method: 'pickup',
          title: 'Farm Pickup',
          description:
              'Collect your produce directly '
              'from the farm.',
          charge: 'Free pickup',
          icon: Icons.location_on_outlined,
        ),

        const SizedBox(height: 12),

        _methodOption(
          method: 'delivery',
          title: 'Home Delivery',
          description:
              'Arrange transportation to '
              'your delivery address.',
          charge: 'Transportation charges apply',
          icon: Icons.local_shipping_outlined,
        ),

        const SizedBox(height: 18),

        if (_selectedMethod == 'pickup')
          _buildPickupForm()
        else
          _buildAddressForm(),

        const SizedBox(height: 18),

        _primaryButton(
          text: _selectedMethod == 'pickup'
              ? 'Request Farm Pickup'
              : 'Request Delivery Quotation',

          onPressed: _submitSelection,
        ),

        if (_details!.hasDelivery) ...[
          const SizedBox(height: 8),

          Center(
            child: TextButton(
              onPressed: _submitting
                  ? null
                  : () {
                      _populateForm(
                        _details!.delivery,
                      );

                      setState(() {
                        _editing = false;
                      });
                    },

              child: const Text('Cancel Changes'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDeliveryStatus() {
    final delivery = _details!.delivery!;

    return _card([
      _sectionTitle('Collection Status'),

      const SizedBox(height: 16),

      _notice(
        delivery.statusLabel,

        icon: delivery.isCompleted
            ? Icons.check_circle_outline
            : Icons.access_time,
      ),

      const SizedBox(height: 12),

      _informationRow(
        'Collection method',
        delivery.methodLabel,
      ),

      _informationRow(
        'Transportation charges',
        delivery.formattedDeliveryCharge,
      ),

      if (delivery.isPickup) ...[
        _informationRow(
          'Preferred pickup date',
          delivery.preferredPickupDate ?? '-',
        ),

        if (delivery.scheduledPickupAt != null)
          _informationRow(
            'Confirmed pickup schedule',
            _formatPickupIst(
              delivery.scheduledPickupAt!,
            ),
          ),
      ],

      if (delivery.trackingReference != null)
        _informationRow(
          'Tracking reference',
          delivery.trackingReference!,
        ),

      const SizedBox(height: 12),

      if (delivery.isPickupRequested)
        const Text(
          'Waiting for the farmer to confirm '
          'your pickup schedule.',
        ),

      if (delivery.isQuotationPending)
        const Text(
          'Your delivery request has been submitted. '
          'Refresh this page to check for the '
          'transportation quotation.',
        ),

      if (delivery.isAwaitingPayment)
        _notice(
          'Quotation accepted. Transportation '
          'payment is pending. Payment integration '
          'will be enabled in the next development stage.',
        ),

      if (delivery.isPreparing)
        const Text(
          'The farmer is preparing your produce.',
        ),

      if (delivery.isReadyForPickup)
        const Text(
          'Your produce is ready for collection.',
        ),

      if (delivery.isDispatched)
        const Text(
          'Your produce has been dispatched.',
        ),

      if (delivery.isCompleted)
        const Text(
          'Your collection has been completed.',
        ),

      if (delivery.isDisputed)
        const Text(
          'Your collection is under review.',
        ),
    ]);
  }

  Widget _buildCollectionLocation() {
    final delivery = _details!.delivery!;

    return _card([
      _sectionTitle(
        delivery.isPickup
            ? 'Pickup Location'
            : 'Delivery Address',
      ),

      const SizedBox(height: 12),

      if (delivery.isPickup) ...[
        Text(
          _details!.farmName,

          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 6),

        Text(_details!.farmLocation),

      ] else ...[
        Text(
          delivery.recipientName ?? '',

          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 6),

        Text(delivery.fullAddress),

        const SizedBox(height: 6),

        Text(delivery.recipientPhone ?? ''),
      ],
    ]);
  }

  Widget _buildQuotation() {
    final delivery = _details!.delivery!;

    return _card([
      _sectionTitle('Transportation Quotation'),

      const SizedBox(height: 14),

      const Text(
        'Delivery charges',

        style: TextStyle(
          color: Colors.black54,
        ),
      ),

      const SizedBox(height: 6),

      Text(
        delivery.formattedDeliveryCharge,

        style: const TextStyle(
          color: primaryColor,
          fontSize: 30,
          fontWeight: FontWeight.bold,
        ),
      ),

      const Divider(height: 28),

      _informationRow(
        'Estimated distance',

        delivery.deliveryDistanceKm == null
            ? '-'
            : '${delivery.deliveryDistanceKm!
                .toStringAsFixed(2)} km',
      ),

      _informationRow(
        'Harvest quantity',

        '${_details!.actualQuantityKg
            ?.toStringAsFixed(3) ?? '-'} kg',
      ),

      if (delivery.quotationRemarks != null) ...[
        const SizedBox(height: 12),

        const Text(
          'Farmer remarks',

          style: TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 6),

        Text(delivery.quotationRemarks!),
      ],

      const SizedBox(height: 16),

      _notice(
        'Pay the agreed transportation charges directly '
        'to the delivery person when receiving your produce. '
        'No online delivery payment is required.',
      ),

      if (_details!.canAcceptQuotation) ...[
        const SizedBox(height: 18),

        _primaryButton(
          text: 'Accept Quotation',
          onPressed: _acceptQuotation,
        ),
      ],
    ]);
  }

  Widget _buildExistingDelivery() {
    final delivery = _details!.delivery!;

    return Column(
      children: [
        _buildDeliveryStatus(),

        const SizedBox(height: 16),

        _buildCollectionLocation(),

        if (delivery.isReadyForPickup ||
          delivery.isDispatched) ...[

        const SizedBox(height: 16),

        _buildOtpCard(),
      ],

        if (delivery.isHomeDelivery &&
            delivery.deliveryChargePaise != null) ...[

          const SizedBox(height: 16),

          _buildQuotation(),
        ],

        if (_details!.canSelectFulfilment) ...[
          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,

            child: OutlinedButton(
              onPressed: _submitting
                  ? null
                  : () {
                      _populateForm(delivery);

                      setState(() {
                        _editing = true;
                      });
                    },

              style: OutlinedButton.styleFrom(
                foregroundColor: primaryColor,

                minimumSize: const Size(0, 48),

                side: const BorderSide(
                  color: primaryColor,
                ),
              ),

              child: const Text(
                'Change Collection Method / Details',
              ),
            ),
          ),
        ],
      ],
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

              const SizedBox(height: 16),

              Text(
                _error ??
                    'Unable to load delivery details.',

                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 16),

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
        physics:
            const AlwaysScrollableScrollPhysics(),

        padding: const EdgeInsets.all(16),

        children: [
          _buildHarvestSummary(),

          const SizedBox(height: 20),

          if (_editing &&
              _details!.canSelectFulfilment)

            _buildSelection()

          else if (_details!.hasDelivery)

            _buildExistingDelivery()

          else

            _notice(
              'Collection is not available '
              'for this order yet.',
            ),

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

          title: const Text('Harvest Collection'),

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
