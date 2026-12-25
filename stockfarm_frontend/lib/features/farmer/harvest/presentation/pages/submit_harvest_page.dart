
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

import '../../models/harvest_model.dart';
import '../../services/harvest_service.dart';

class SubmitHarvestPage extends StatefulWidget {
  final HarvestModel harvest;
  final HarvestService service;

  const SubmitHarvestPage({
    super.key,
    required this.harvest,
    required this.service,
  });

  @override
  State<SubmitHarvestPage> createState() =>
      _SubmitHarvestPageState();
}

class _SubmitHarvestPageState
    extends State<SubmitHarvestPage> {

  static const green = Color(0xFF214D35);
  static const cream = Color(0xFFF7F7EE);

  final _formKey = GlobalKey<FormState>();

  final _yieldController = TextEditingController();
  final _descriptionController = TextEditingController();

  DateTime? _harvestDate;

  PlatformFile? _image;

  bool _isSubmitting = false;

  @override
  void dispose() {
    _yieldController.dispose();
    _descriptionController.dispose();

    super.dispose();
  }

  String _formatDate(DateTime date) {
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // ==========================================
  // SELECT HARVEST DATE
  // ==========================================

  Future<void> _selectDate() async {
    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final firstDate = DateTime.parse(
      widget.harvest.cultivationStartDate,
    );

    if (firstDate.isAfter(today)) {
      _showMessage(
        'Cultivation has not started yet.',
      );

      return;
    }

    final selected = await showDatePicker(
      context: context,

      initialDate: _harvestDate ?? today,

      firstDate: firstDate,

      lastDate: today,
    );

    if (selected == null || !mounted) return;

    setState(() {
      _harvestDate = selected;
    });
  }

  // ==========================================
  // SELECT EVIDENCE IMAGE
  // ==========================================

  Future<void> _pickImage() async {
  try {
    debugPrint('Opening harvest evidence picker');

    final files = await FilePicker.pickFiles(
      type: FileType.image,
    );

    debugPrint('Picker result: $files');

    if (!mounted) return;

    if (files == null || files.isEmpty) {
      debugPrint('No image selected');
      return;
    }

    final file = files.first;

    debugPrint('Selected file: ${file.name}');
    debugPrint('Selected path: ${file.path}');

    if (file.path == null || file.path!.isEmpty) {
      _showMessage('Unable to access selected image.');
      return;
    }

    final imageFile = File(file.path!);

    if (!await imageFile.exists()) {
      _showMessage('Selected image does not exist.');
      return;
    }

    final fileSize = await imageFile.length();

    debugPrint('Image size: $fileSize bytes');

    if (!mounted) return;

    if (fileSize > 5 * 1024 * 1024) {
      _showMessage('Image must not exceed 5 MB.');
      return;
    }

    final extension = file.name.split('.').last.toLowerCase();

    if (!['jpg', 'jpeg', 'png'].contains(extension)) {
      _showMessage('Only JPEG and PNG images are allowed.');
      return;
    }

    setState(() {
      _image = file;
    });

    debugPrint('Harvest evidence selected successfully');

  } catch (e, stackTrace) {
    debugPrint('Evidence picker error: $e');
    debugPrintStack(stackTrace: stackTrace);

    _showMessage('Unable to select image: $e');
  }
}
  // ==========================================
  // SUBMIT REPORT
  // ==========================================

  Future<void> _submit() async {
    if (_isSubmitting) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_harvestDate == null) {
      _showMessage('Select harvest date.');
      return;
    }

    if (_image == null || _image!.path == null) {
      _showMessage('Upload harvest evidence.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,

      builder: (dialogContext) => AlertDialog(
        title: const Text('Submit Harvest'),

        content: const Text(
          'Your harvest report will be submitted '
          'for independent verification. '
          'Submitted details cannot be edited.',
        ),

        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),

            child: const Text('Cancel'),
          ),

          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),

            child: const Text('Submit'),
          ),
        ],
      ),
    );

    if (
      confirmed != true ||
      !mounted ||
      _isSubmitting
    ) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final message = await widget.service.submitHarvest(
        cropId: widget.harvest.cropId,

        reportedYieldKg:
            _yieldController.text.trim(),

        harvestDate: _formatDate(_harvestDate!),

        description:
            _descriptionController.text.trim(),

        filePath: _image!.path!,
        fileName: _image!.name,
      );

      if (!mounted) return;

      _showMessage(message);

      Navigator.pop(context, true);

    } catch (e) {
      _showMessage(e.toString());

    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  InputDecoration _decoration(
    String label, {
    String? hint,
    String? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      suffixText: suffix,

      filled: true,
      fillColor: Colors.white,

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  // ==========================================
  // UI
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSubmitting,

      child: Scaffold(
        backgroundColor: cream,

        appBar: AppBar(
          title: const Text('Submit Harvest'),
          backgroundColor: cream,
        ),

        body: Form(
          key: _formKey,

          child: ListView(
            padding: const EdgeInsets.all(18),

            children: [

              Container(
                padding: const EdgeInsets.all(20),

                decoration: BoxDecoration(
                  color: green,
                  borderRadius: BorderRadius.circular(18),
                ),

                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      widget.harvest.cropName,

                      style: const TextStyle(
                        fontSize: 22,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    Text(
                      widget.harvest.farmName,

                      style: const TextStyle(
                        color: Colors.white70,
                      ),
                    ),

                    const Divider(color: Colors.white24),

                    const Text(
                      'Expected Harvest',
                      style: TextStyle(
                        color: Colors.white70,
                      ),
                    ),

                    Text(
                      '${widget.harvest.expectedYieldKg.toStringAsFixed(2)} kg',

                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              TextFormField(
                controller: _yieldController,

                enabled: !_isSubmitting,

                keyboardType:
                    const TextInputType.numberWithOptions(
                  decimal: true,
                ),

                decoration: _decoration(
                  'Actual Harvest Quantity',
                  hint: 'Enter harvested quantity',
                  suffix: 'kg',
                ),

                validator: (value) {
                  final input = value?.trim() ?? '';

                  final quantity = double.tryParse(input);

                  if (
                    !RegExp(
                      r'^\d{1,11}(\.\d{1,3})?$',
                    ).hasMatch(input) ||
                    quantity == null ||
                    quantity <= 0
                  ) {
                    return 'Enter a valid positive quantity';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 18),

              InkWell(
                onTap: _isSubmitting
                    ? null
                    : _selectDate,

                child: InputDecorator(
                  decoration: _decoration(
                    'Actual Harvest Date',
                  ),

                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _harvestDate == null
                              ? 'Select date'
                              : _formatDate(_harvestDate!),
                        ),
                      ),

                      const Icon(
                        Icons.calendar_today,
                        color: green,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),

              TextFormField(
                controller: _descriptionController,

                enabled: !_isSubmitting,

                maxLines: 5,
                maxLength: 2000,

                decoration: _decoration(
                  'Harvest Description',
                  hint: 'Describe harvesting and crop quality',
                ),

                validator: (value) {
                  if ((value?.trim().length ?? 0) < 10) {
                    return 'Enter at least 10 characters';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 12),

              const Text(
                'Harvest Evidence',

                style: TextStyle(
                  fontSize: 18,
                  color: green,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              if (_image == null)
                OutlinedButton.icon(
                  onPressed: _isSubmitting
                      ? null
                      : _pickImage,

                  icon: const Icon(Icons.add_a_photo),

                  label: const Text(
                    'Select Evidence Image',
                  ),
                )
              else
                Column(
                  children: [
                    ClipRRect(
                      borderRadius:
                          BorderRadius.circular(14),

                      child: Image.file(
                        File(_image!.path!),

                        height: 200,
                        width: double.infinity,

                        fit: BoxFit.cover,
                      ),
                    ),

                    ListTile(
                      title: Text(_image!.name),

                      subtitle: Text(
                        '${(File(_image!.path!).lengthSync() / 1024).toStringAsFixed(0)} KB',
                      ),

                      trailing: IconButton(
                        onPressed: _isSubmitting
                            ? null
                            : () {
                                setState(() {
                                  _image = null;
                                });
                              },

                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                      ),
                    ),
                  ],
                ),

              const Text(
                'JPEG or PNG • Maximum 5 MB',

                style: TextStyle(
                  color: Colors.black54,
                  fontSize: 12,
                ),
              ),

              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(14),

                decoration: BoxDecoration(
                  color: const Color(0xFFE5EDDE),
                  borderRadius: BorderRadius.circular(12),
                ),

                child: const Text(
                  'Actual customer quantities will be '
                  'calculated only after independent '
                  'harvest verification.',
                  style: TextStyle(color: green),
                ),
              ),

              const SizedBox(height: 24),

              SizedBox(
                height: 52,

                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: green,
                  ),

                  onPressed: _isSubmitting
                      ? null
                      : _submit,

                  child: _isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,

                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Submit for Verification',
                        ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
