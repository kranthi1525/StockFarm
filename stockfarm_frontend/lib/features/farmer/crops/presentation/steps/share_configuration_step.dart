import 'package:flutter/material.dart';

import '../../models/crop_details_model.dart';

import '../widgets/crop_form_helpers.dart';

class ShareConfigurationStep extends StatefulWidget {
  final CropDetailsModel details;

  final bool isSaving;

  final Future<void> Function(
    String listingTitle,
    String pricePerShare,
    String purchaseDeadline,
  ) onSave;

  const ShareConfigurationStep({
    super.key,
    required this.details,
    required this.isSaving,
    required this.onSave,
  });

  @override
  State<ShareConfigurationStep> createState() =>
      _ShareConfigurationStepState();
}

class _ShareConfigurationStepState
    extends State<ShareConfigurationStep> {

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;

  late final TextEditingController _priceController;

  DateTime? _deadline;

  static const int _totalShares = 100;

  @override
  void initState() {
    super.initState();

    final listing = widget.details.listing;

    _titleController = TextEditingController(
      text: listing?.listingTitle ??
          '${widget.details.crop.displayName} Harvest',
    );

    _priceController = TextEditingController(
      text: listing?.pricePerShare
              .toStringAsFixed(2) ??
          '',
    );

    if (listing != null) {
      _deadline = DateTime.tryParse(
        listing.purchaseDeadline,
      );
    }
  }

  @override
  void dispose() {
    _titleController.dispose();

    _priceController.dispose();

    super.dispose();
  }

  double get _pricePerShare {
    final price = double.tryParse(
      _priceController.text.trim(),
    );

    if (price == null ||
        !price.isFinite ||
        price < 0) {
      return 0;
    }

    return price;
  }

  double get _expectedYield =>
      widget.details.crop.expectedYieldKg;

  double get _totalListingValue =>
      _pricePerShare * _totalShares;

  double get _quantityPerShare =>
      _expectedYield / _totalShares;

  double get _estimatedPricePerKg =>
      _expectedYield > 0
          ? _totalListingValue / _expectedYield
          : 0;

  Future<void> _pickDeadline() async {

    final now = cropNowIST();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final harvestDate = DateTime.parse(
      widget.details.crop.expectedHarvestDate,
    );

    final lastDate = harvestDate.subtract(
      const Duration(days: 1),
    );

    if (lastDate.isBefore(today)) {
      showCropMessage(
        context,
        'No valid purchase deadline is available. '
        'Update the expected harvest date first.',

        isError: true,
      );

      return;
    }

    DateTime initialDate = _deadline ?? lastDate;

    if (initialDate.isBefore(today)) {
      initialDate = today;
    }

    if (initialDate.isAfter(lastDate)) {
      initialDate = lastDate;
    }

    final date = await showDatePicker(
      context: context,

      initialDate: initialDate,

      firstDate: today,

      lastDate: lastDate,
    );

    if (!mounted || date == null) return;

    final time = await showTimePicker(
      context: context,

      initialTime: _deadline == null
          ? const TimeOfDay(hour: 18, minute: 0)
          : TimeOfDay.fromDateTime(_deadline!),
    );

    if (!mounted || time == null) return;

    final selectedDeadline = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    if (!selectedDeadline.isAfter(cropNowIST())) {
      showCropMessage(
        context,
        'Purchase deadline must be in the future',
        isError: true,
      );

      return;
    }

    setState(() {
      _deadline = selectedDeadline;
    });
  }

  String? _validatePrice(String? value) {

    final text = value?.trim() ?? '';

    if (!RegExp(r'^\d+(\.\d{1,2})?$')
        .hasMatch(text)) {
      return 'Enter a valid price with up to 2 decimals';
    }

    final price = double.tryParse(text);

    if (price == null ||
        !price.isFinite ||
        price <= 0 ||
        price > 9999999999.99) {
      return 'Enter a valid positive share price';
    }

    return null;
  }

  Future<void> _save() async {

    if (widget.isSaving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_deadline == null) {
      showCropMessage(
        context,
        'Select a purchase deadline',
        isError: true,
      );

      return;
    }

    if (!_deadline!.isAfter(cropNowIST())) {
      showCropMessage(
        context,
        'Purchase deadline must be in the future',
        isError: true,
      );

      return;
    }

    final harvestDate = DateTime.parse(
      widget.details.crop.expectedHarvestDate,
    );

    if (!_deadline!.isBefore(harvestDate)) {
      showCropMessage(
        context,
        'Purchase deadline must be before harvest date',
        isError: true,
      );

      return;
    }

    await widget.onSave(
      _titleController.text.trim(),
      _priceController.text.trim(),
      formatCropDateTime(_deadline!),
    );
  }

  Widget _summaryValue(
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
            child: Text(
              label,

              style: const TextStyle(
                color: Colors.white70,
              ),
            ),
          ),

          const SizedBox(width: 10),

          Flexible(
            child: Text(
              value,

              textAlign: TextAlign.end,

              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: cropPrimaryColor,

        borderRadius: BorderRadius.circular(18),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            'ESTIMATED TOTAL LISTING VALUE',

            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              letterSpacing: 0.7,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            '₹${_totalListingValue.toStringAsFixed(2)}',

            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),

          const Divider(color: Colors.white24),

          _summaryValue(
            'Total Shares',
            '$_totalShares',
          ),

          _summaryValue(
            'Expected Yield',
            '${_expectedYield.toStringAsFixed(2)} kg',
          ),

          _summaryValue(
            'Expected Quantity per Share',
            '${_quantityPerShare.toStringAsFixed(2)} kg',
          ),

          _summaryValue(
            'Estimated Price per kg',
            '₹${_estimatedPricePerKg.toStringAsFixed(2)}',
          ),

          const Divider(color: Colors.white24),

          const Text(
            'Each share represents 1% of the '
            'final verified harvest.',

            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            'Share Configuration',

            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: cropPrimaryColor,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Configure how customers can purchase '
            'shares of your future harvest.',
          ),

          const SizedBox(height: 24),

          TextFormField(
            controller: _titleController,

            enabled: !widget.isSaving,

            maxLength: 180,

            decoration: cropInputDecoration(
              'Listing Title',
            ),

            validator: (value) {
              if (value == null ||
                  value.trim().length < 3) {
                return 'Enter a valid listing title';
              }

              return null;
            },
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: InputDecorator(
                  decoration: cropInputDecoration(
                    'Expected Yield',
                  ),

                  child: Text(
                    '${_expectedYield.toStringAsFixed(2)} kg',
                  ),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: InputDecorator(
                  decoration: cropInputDecoration(
                    'Total Shares',
                    icon: Icons.lock_outline,
                  ),

                  child: const Text('100'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          TextFormField(
            controller: _priceController,

            enabled: !widget.isSaving,

            keyboardType:
                const TextInputType.numberWithOptions(
              decimal: true,
            ),

            decoration: cropInputDecoration(
              'Price per Share',
              icon: Icons.currency_rupee,
            ),

            validator: _validatePrice,

            onChanged: (_) {
              setState(() {});
            },
          ),

          const SizedBox(height: 16),

          InkWell(
            onTap: widget.isSaving
                ? null
                : _pickDeadline,

            child: InputDecorator(
              decoration: cropInputDecoration(
                'Purchase Deadline (IST)',
                icon: Icons.calendar_month_outlined,
              ),

              child: Text(
                _deadline == null
                    ? 'Select date and time'
                    : formatCropDateTime(_deadline!),
              ),
            ),
          ),

          const SizedBox(height: 8),

          Text(
            'Expected harvest: '
            '${widget.details.crop.expectedHarvestDate}',

            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
          ),

          const SizedBox(height: 24),

          _buildSummary(),

          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.all(14),

            decoration: BoxDecoration(
              color: Colors.orange.shade50,

              borderRadius:
                  BorderRadius.circular(12),
            ),

            child: const Row(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Icon(
                  Icons.info_outline,
                  color: Colors.orange,
                ),

                SizedBox(width: 10),

                Expanded(
                  child: Text(
                    'Expected harvest quantities are '
                    'estimates. Customers will receive '
                    'their proportional allocation '
                    'based on actual verified production.',

                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,

            child: FilledButton(
              onPressed:
                  widget.isSaving ? null : _save,

              style: FilledButton.styleFrom(
                backgroundColor: cropPrimaryColor,

                padding: const EdgeInsets.symmetric(
                  vertical: 16,
                ),
              ),

              child: widget.isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,

                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('Save & Continue'),
            ),
          ),
        ],
      ),
    );
  }
}