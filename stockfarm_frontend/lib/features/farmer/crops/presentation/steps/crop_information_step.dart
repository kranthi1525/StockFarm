import 'package:flutter/material.dart';

import '../../models/approved_farm_model.dart';
import '../../models/crop_model.dart';
import '../../services/crop_service.dart';

import '../widgets/crop_form_helpers.dart';

class CropInformationStep extends StatefulWidget {
  final CropService service;

  final CropModel? crop;

  final bool isSaving;

  final Future<void> Function(
    Map<String, dynamic> data,
  ) onSave;

  const CropInformationStep({
    super.key,
    required this.service,
    this.crop,
    required this.isSaving,
    required this.onSave,
  });

  @override
  State<CropInformationStep> createState() =>
      _CropInformationStepState();
}

class _CropInformationStepState
    extends State<CropInformationStep> {

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _varietyController;
  late final TextEditingController _areaController;
  late final TextEditingController _irrigationController;
  late final TextEditingController _yieldController;
  late final TextEditingController _descriptionController;

  List<ApprovedFarmModel> _farms = [];

  ApprovedFarmModel? _selectedFarm;

  bool _isLoading = true;

  String? _error;

  String _category = 'cereals';

  String _farmingMethod = 'conventional';

  DateTime? _startDate;

  DateTime? _harvestDate;

  static const _categories = [
    'cereals',
    'pulses',
    'vegetables',
    'fruits',
    'oilseeds',
    'spices',
    'millets',
    'other',
  ];

  static const _farmingMethods = [
    'conventional',
    'organic',
    'mixed',
    'other',
  ];

  @override
  void initState() {
    super.initState();

    final crop = widget.crop;

    _nameController = TextEditingController(
      text: crop?.cropName ?? '',
    );

    _varietyController = TextEditingController(
      text: crop?.cropVariety ?? '',
    );

    _areaController = TextEditingController(
      text: crop?.cultivationArea.toString() ?? '',
    );

    _irrigationController = TextEditingController(
      text: crop?.irrigationType ?? '',
    );

    _yieldController = TextEditingController(
      text: crop?.expectedYieldKg.toString() ?? '',
    );

    _descriptionController = TextEditingController(
      text: crop?.description ?? '',
    );

    _category = crop?.cropCategory ?? 'cereals';

    _farmingMethod =
        crop?.farmingMethod ?? 'conventional';

    if (crop != null) {
      _startDate = DateTime.tryParse(
        crop.cultivationStartDate,
      );

      _harvestDate = DateTime.tryParse(
        crop.expectedHarvestDate,
      );
    }

    _loadFarms();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _varietyController.dispose();
    _areaController.dispose();
    _irrigationController.dispose();
    _yieldController.dispose();
    _descriptionController.dispose();

    super.dispose();
  }

  Future<void> _loadFarms() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final farms =
          await widget.service.getApprovedFarms();

      if (!mounted) return;

      ApprovedFarmModel? selectedFarm;

      final existingFarmId =
          _selectedFarm?.id ?? widget.crop?.farmId;

      for (final farm in farms) {
        if (farm.id == existingFarmId) {
          selectedFarm = farm;
          break;
        }
      }

      setState(() {
        _farms = farms;
        _selectedFarm = selectedFarm;
      });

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

  Future<void> _pickDate({
    required bool isStartDate,
  }) async {

    final now = cropNowIST();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    DateTime firstDate = today;

    if (isStartDate) {
      // Allow an existing draft's original date
      // to remain selectable.

      if (_startDate != null &&
          _startDate!.isBefore(today)) {
        firstDate = _startDate!;
      }
    } else {
      if (_startDate == null) {
        showCropMessage(
          context,
          'Select cultivation start date first',
          isError: true,
        );

        return;
      }

      firstDate = _startDate!.add(
        const Duration(days: 1),
      );
    }

    DateTime initialDate = isStartDate
        ? (_startDate ?? today)
        : (_harvestDate ??
            _startDate!.add(
              const Duration(days: 90),
            ));

    if (initialDate.isBefore(firstDate)) {
      initialDate = firstDate;
    }

    final lastDate = DateTime(
      now.year + 10,
      12,
      31,
    );

    if (initialDate.isAfter(lastDate)) {
      initialDate = lastDate;
    }

    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );

    if (!mounted || selected == null) return;

    setState(() {
      if (isStartDate) {
        _startDate = selected;

        if (_harvestDate != null &&
            !_harvestDate!.isAfter(selected)) {
          _harvestDate = null;
        }
      } else {
        _harvestDate = selected;
      }
    });
  }

  String? _validateArea(String? value) {
    final area = double.tryParse(
      value?.trim() ?? '',
    );

    if (area == null ||
        !area.isFinite ||
        area < 0.0001) {
      return 'Enter a valid cultivation area';
    }

    if (_selectedFarm != null &&
        area > _selectedFarm!.landArea) {
      return 'Area exceeds registered farm area';
    }

    if (!RegExp(r'^\d+(\.\d{1,4})?$')
        .hasMatch(value!.trim())) {
      return 'Maximum four decimal places';
    }

    return null;
  }

  String? _validateYield(String? value) {
    final quantity = double.tryParse(
      value?.trim() ?? '',
    );

    if (quantity == null ||
        !quantity.isFinite ||
        quantity < 0.001 ||
        quantity > 99999999999.999) {
      return 'Enter a valid expected yield';
    }

    if (!RegExp(r'^\d+(\.\d{1,3})?$')
        .hasMatch(value!.trim())) {
      return 'Maximum three decimal places';
    }

    return null;
  }

  String? _optionalText(
    TextEditingController controller,
  ) {
    final value = controller.text.trim();

    return value.isEmpty ? null : value;
  }

  Future<void> _save() async {
    if (widget.isSaving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedFarm == null) {
      showCropMessage(
        context,
        'Select an approved farm',
        isError: true,
      );

      return;
    }

    if (_startDate == null ||
        _harvestDate == null) {
      showCropMessage(
        context,
        'Select both cultivation and harvest dates',
        isError: true,
      );

      return;
    }

    if (!_harvestDate!.isAfter(_startDate!)) {
      showCropMessage(
        context,
        'Harvest date must be after cultivation start',
        isError: true,
      );

      return;
    }

    final data = <String, dynamic>{

      'farm_id': _selectedFarm!.id,

      'crop_category': _category,

      'crop_name': _nameController.text.trim(),

      'crop_variety':
          _optionalText(_varietyController),

      'description':
          _optionalText(_descriptionController),

      'cultivation_area':
          _areaController.text.trim(),

      'land_area_unit':
          _selectedFarm!.landAreaUnit,

      'farming_method': _farmingMethod,

      'irrigation_type':
          _optionalText(_irrigationController),

      'cultivation_start_date':
          formatCropDate(_startDate!),

      'expected_harvest_date':
          formatCropDate(_harvestDate!),

      'expected_yield_kg':
          _yieldController.text.trim(),
    };

    await widget.onSave(data);
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    String? hint,
    String? suffix,
    int? maxLength,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),

      child: TextFormField(
        controller: controller,
        enabled: !widget.isSaving,
        maxLength: maxLength,
        maxLines: maxLines,
        keyboardType: keyboardType,
        validator: validator,

        decoration: cropInputDecoration(
          label,
          hint: hint,
          suffix: suffix,
        ),
      ),
    );
  }

  Widget _dateField({
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: widget.isSaving ? null : onTap,

      borderRadius: BorderRadius.circular(12),

      child: InputDecorator(
        decoration: cropInputDecoration(
          label,
          icon: Icons.calendar_today_outlined,
        ),

        child: Text(
          date == null
              ? 'Select date'
              : formatCropDate(date),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_error != null) {
      return Column(
        children: [
          Text(_error!),

          const SizedBox(height: 12),

          OutlinedButton(
            onPressed: _loadFarms,
            child: const Text('Retry'),
          ),
        ],
      );
    }

    if (_farms.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),

        child: Column(
          children: [
            Icon(
              Icons.agriculture_outlined,
              size: 48,
              color: cropPrimaryColor,
            ),

            SizedBox(height: 12),

            Text(
              'No approved farms available',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            SizedBox(height: 8),

            Text(
              'Register a farm and obtain approval '
              'before registering a crop.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Form(
      key: _formKey,

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [

          const Text(
            'Crop Information',

            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: cropPrimaryColor,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Enter the crop and cultivation details.',
          ),

          const SizedBox(height: 24),

          DropdownButtonFormField<int>(
            initialValue: _selectedFarm?.id,

            isExpanded: true,

            decoration: cropInputDecoration(
              'Select Approved Farm',
              icon: Icons.location_on_outlined,
            ),

            items: _farms.map((farm) {
              return DropdownMenuItem<int>(
                value: farm.id,

                child: Text(
                  farm.farmName,
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).toList(),

            // Existing crop remains linked
            // to its original farm.

            onChanged: widget.isSaving ||
                    widget.crop != null
                ? null
                : (id) {
                    if (id == null) return;

                    setState(() {
                      _selectedFarm = _farms.firstWhere(
                        (farm) => farm.id == id,
                      );
                    });
                  },

            validator: (value) => value == null
                ? 'Select an approved farm'
                : null,
          ),

          if (_selectedFarm != null) ...[
            const SizedBox(height: 12),

            Container(
              width: double.infinity,

              padding: const EdgeInsets.all(14),

              decoration: BoxDecoration(
                color: cropPrimaryColor.withValues(
                  alpha: 0.08,
                ),

                borderRadius:
                    BorderRadius.circular(12),
              ),

              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [
                  Text(
                    'Registered area: '
                    '${_selectedFarm!.formattedArea}',

                    style: const TextStyle(
                      color: cropPrimaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  Text(_selectedFarm!.location),

                  const SizedBox(height: 5),

                  const Text(
                    'Available area will be validated '
                    'against existing cultivation schedules.',

                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          DropdownButtonFormField<String>(
            initialValue: _category,

            decoration: cropInputDecoration(
              'Crop Category',
            ),

            items: _categories.map((category) {
              return DropdownMenuItem(
                value: category,
                child: Text(
                  cropDisplayLabel(category),
                ),
              );
            }).toList(),

            onChanged: widget.isSaving
                ? null
                : (value) {
                    if (value != null) {
                      setState(() => _category = value);
                    }
                  },
          ),

          const SizedBox(height: 16),

          _field(
            controller: _nameController,
            label: 'Crop Name',
            hint: 'Rice',
            maxLength: 100,

            validator: (value) {
              if (value == null ||
                  value.trim().length < 2) {
                return 'Enter a valid crop name';
              }

              return null;
            },
          ),

          _field(
            controller: _varietyController,
            label: 'Crop Variety (Optional)',
            hint: 'Sona Masoori',
            maxLength: 100,
          ),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Expanded(
                flex: 2,

                child: _field(
                  controller: _areaController,
                  label: 'Cultivation Area',

                  keyboardType:
                      const TextInputType.numberWithOptions(
                    decimal: true,
                  ),

                  validator: _validateArea,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: InputDecorator(
                  decoration: cropInputDecoration(
                    'Unit',
                  ),

                  child: Text(
                    _selectedFarm?.landAreaUnit ?? '—',
                  ),
                ),
              ),
            ],
          ),

          DropdownButtonFormField<String>(
            initialValue: _farmingMethod,

            decoration: cropInputDecoration(
              'Farming Method',
            ),

            items: _farmingMethods.map((method) {
              return DropdownMenuItem(
                value: method,

                child: Text(
                  cropDisplayLabel(method),
                ),
              );
            }).toList(),

            onChanged: widget.isSaving
                ? null
                : (value) {
                    if (value != null) {
                      setState(
                        () => _farmingMethod = value,
                      );
                    }
                  },
          ),

          const SizedBox(height: 16),

          _field(
            controller: _irrigationController,
            label: 'Irrigation Type (Optional)',
            hint: 'Borewell',
            maxLength: 100,
          ),

          _dateField(
            label: 'Cultivation Start Date',
            date: _startDate,

            onTap: () => _pickDate(
              isStartDate: true,
            ),
          ),

          const SizedBox(height: 16),

          _dateField(
            label: 'Expected Harvest Date',
            date: _harvestDate,

            onTap: () => _pickDate(
              isStartDate: false,
            ),
          ),

          const SizedBox(height: 16),

          _field(
            controller: _yieldController,
            label: 'Expected Yield',
            suffix: 'kg',

            keyboardType:
                const TextInputType.numberWithOptions(
              decimal: true,
            ),

            validator: _validateYield,
          ),

          _field(
            controller: _descriptionController,
            label: 'Crop Description (Optional)',
            maxLines: 4,
            maxLength: 2000,
          ),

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
                      height: 22,
                      width: 22,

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