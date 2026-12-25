import 'package:flutter/material.dart';

import '../../models/crop_details_model.dart';
import '../../services/crop_service.dart';

import '../steps/crop_information_step.dart';
import '../steps/crop_images_step.dart';
import '../steps/share_configuration_step.dart';
import '../steps/crop_review_step.dart';

import '../widgets/crop_form_helpers.dart';

class CropRegistrationPage extends StatefulWidget {
  final CropService service;

  final CropDetailsModel? initialDetails;

  const CropRegistrationPage({
    super.key,
    required this.service,
    this.initialDetails,
  });

  @override
  State<CropRegistrationPage> createState() =>
      _CropRegistrationPageState();
}

class _CropRegistrationPageState
    extends State<CropRegistrationPage> {

  final ScrollController _scrollController =
      ScrollController();

  int _currentStep = 0;

  int? _cropId;

  CropDetailsModel? _details;

  bool _isSaving = false;

  bool _isImageBusy = false;

  bool _isSubmitting = false;

  static const _stepTitles = [
    'Information',
    'Images',
    'Shares',
    'Review',
  ];

  bool get _isBusy =>
      _isSaving ||
      _isImageBusy ||
      _isSubmitting;

  bool get _isEditing =>
      widget.initialDetails != null;

  @override
  void initState() {
    super.initState();

    _details = widget.initialDetails;

    _cropId = _details?.crop.id;
  }

  @override
  void dispose() {
    _scrollController.dispose();

    super.dispose();
  }

  void _goToStep(int step) {
    if (!mounted || step < 0 || step > 3) {
      return;
    }

    setState(() {
      _currentStep = step;
    });

    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  Future<void> _refreshDetails() async {

    if (_cropId == null) {
      throw StateError(
        'Crop must be created first',
      );
    }

    final details = await widget.service.getcrop(
      cropId: _cropId!,
    );

    if (!mounted) return;

    setState(() {
      _details = details;
    });
  }

  void _ensureEditable() {
    if (_details?.isEditable != true) {
      throw StateError(
        'This crop is no longer editable',
      );
    }
  }

  Future<void> _saveCropInformation(
    Map<String, dynamic> data,
  ) async {

    if (_isBusy) return;

    setState(() {
      _isSaving = true;
    });

    try {

      if (_cropId == null) {

        // Create a new crop only once.

        final cropId =
            await widget.service.createCrop(
          data: data,
        );

        if (!mounted) return;

        setState(() {
          _cropId = cropId;
        });

      } else {

        // Existing crop: update the same record.

        await widget.service.updateCrop(
          cropId: _cropId!,
          data: data,
        );
      }

      await _refreshDetails();

      if (!mounted) return;

      _ensureEditable();

      _goToStep(1);

      showCropMessage(
        context,
        'Crop information saved',
      );

    } catch (e) {
      if (!mounted) return;

      showCropMessage(
        context,
        e.toString(),
        isError: true,
      );

    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _saveShareConfiguration(
    String listingTitle,
    String pricePerShare,
    String purchaseDeadline,
  ) async {

    if (_isBusy || _cropId == null) return;

    setState(() {
      _isSaving = true;
    });

    try {

      _ensureEditable();

      await widget.service.saveListing(
        cropId: _cropId!,

        listingTitle: listingTitle,

        pricePerShare: pricePerShare,

        purchaseDeadline: purchaseDeadline,
      );

      await _refreshDetails();

      if (!mounted) return;

      _ensureEditable();

      if (_details?.listing == null) {
        throw StateError(
          'Share configuration could not be retrieved',
        );
      }

      _goToStep(3);

      showCropMessage(
        context,
        'Share configuration saved',
      );

    } catch (e) {
      if (!mounted) return;

      showCropMessage(
        context,
        e.toString(),
        isError: true,
      );

    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _submitCrop() async {

    if (_isBusy || _cropId == null) return;

    setState(() {
      _isSubmitting = true;
    });

    try {

      // Retrieve latest server data before submission.

      await _refreshDetails();

      if (!mounted) return;

      if (_details?.canSubmit != true) {
        throw StateError(
          'Complete all submission requirements first',
        );
      }

      await widget.service.submitListing(
        cropId: _cropId!,
      );

      if (!mounted) return;

      setState(() {
        _isSubmitting = false;
      });

      Navigator.pop(context, true);

    } catch (e) {
      if (!mounted) return;

      showCropMessage(
        context,
        e.toString(),
        isError: true,
      );

    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _handleImageBusy(bool busy) {
    if (!mounted) return;

    setState(() {
      _isImageBusy = busy;
    });
  }

  Widget _buildProgressIndicator() {
    return Container(
      color: Colors.white,

      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 18,
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: List.generate(7, (index) {

          // Even positions: step circles.
          // Odd positions: connecting lines.

          if (index.isOdd) {

            final previousStep = index ~/ 2;

            return Expanded(
              child: Padding(
                padding: const EdgeInsets.only(
                  top: 16,
                ),

                child: Container(
                  height: 2,

                  color: previousStep < _currentStep
                      ? cropPrimaryColor
                      : Colors.grey.shade300,
                ),
              ),
            );
          }

          final step = index ~/ 2;

          final isCompleted =
              step < _currentStep;

          final isCurrent =
              step == _currentStep;

          final isHighlighted =
              isCompleted || isCurrent;

          return SizedBox(
            width: 65,

            child: Column(
              children: [
                Container(
                  width: 34,
                  height: 34,

                  decoration: BoxDecoration(
                    shape: BoxShape.circle,

                    color: isHighlighted
                        ? cropPrimaryColor
                        : Colors.grey.shade200,
                  ),

                  child: Center(
                    child: isCompleted
                        ? const Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 18,
                          )
                        : Text(
                            '${step + 1}',

                            style: TextStyle(
                              color: isCurrent
                                  ? Colors.white
                                  : Colors.grey.shade700,

                              fontWeight:
                                  FontWeight.bold,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  _stepTitles[step],

                  textAlign: TextAlign.center,

                  style: TextStyle(
                    fontSize: 10,

                    color: isHighlighted
                        ? cropPrimaryColor
                        : Colors.grey,

                    fontWeight: isCurrent
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStep() {

    if (_currentStep != 0 && _details == null) {
      return const Center(
        child: Text(
          'Save crop information before continuing',
        ),
      );
    }

    switch (_currentStep) {

      case 0:

        return CropInformationStep(
          service: widget.service,

          crop: _details?.crop,

          isSaving: _isSaving,

          onSave: _saveCropInformation,
        );

      case 1:

        return CropImagesStep(
          details: _details!,

          service: widget.service,

          onChanged: _refreshDetails,

          onBusyChanged: _handleImageBusy,

          onContinue: () {
            if (!_isBusy &&
                _details!.hasImages) {
              _goToStep(2);
            }
          },
        );

      case 2:

        return ShareConfigurationStep(
          details: _details!,

          isSaving: _isSaving,

          onSave: _saveShareConfiguration,
        );

      case 3:

        return CropReviewStep(
          details: _details!,

          isSubmitting: _isSubmitting,

          onSubmit: _submitCrop,
        );

      default:

        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {

    final isReadOnly =
        _details != null &&
        !_details!.isEditable;

    return PopScope(
      canPop: !_isBusy,

      child: Scaffold(
        backgroundColor: cropBackgroundColor,

        appBar: AppBar(
          title: Text(
            _isEditing
                ? 'Edit Crop'
                : 'Register New Crop',
          ),

          backgroundColor: Colors.white,

          foregroundColor: cropPrimaryColor,

          elevation: 0,

          automaticallyImplyLeading: !_isBusy,
        ),

        body: SafeArea(
          child: Column(
            children: [

              _buildProgressIndicator(),

              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,

                  padding: const EdgeInsets.all(18),

                  child: isReadOnly
                      ? const Padding(
                          padding: EdgeInsets.all(24),

                          child: Text(
                            'This crop is no longer '
                            'editable. Return to the '
                            'crop details page.',
                          ),
                        )
                      : _buildStep(),
                ),
              ),

              if (_currentStep > 0 && !isReadOnly)
                Container(
                  width: double.infinity,

                  color: Colors.white,

                  padding: const EdgeInsets.all(12),

                  child: OutlinedButton.icon(
                    onPressed: _isBusy
                        ? null
                        : () => _goToStep(
                              _currentStep - 1,
                            ),

                    icon: const Icon(
                      Icons.arrow_back,
                    ),

                    label: const Text(
                      'Previous Step',
                    ),

                    style: OutlinedButton.styleFrom(
                      foregroundColor: cropPrimaryColor,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}