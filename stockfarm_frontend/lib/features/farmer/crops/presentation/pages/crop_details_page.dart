import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../models/crop_details_model.dart';
import '../../services/crop_service.dart';

import '../steps/crop_images_step.dart';

import '../widgets/crop_form_helpers.dart';
import '../widgets/share_summary_card.dart';

import 'crop_registration_page.dart';

import 'package:stockfarm/core/constants/api_constants.dart';
import 'package:stockfarm/core/network/api_client.dart';
import 'package:stockfarm/core/storage/token_storage.dart';

import 'package:stockfarm/features/farmer/harvest/services/harvest_service.dart';

import 'package:stockfarm/features/farmer/harvest/presentation/pages/harvest_page.dart';

import 'cultivation_updates_page.dart';

class CropDetailsPage extends StatefulWidget {
  final int cropId;

  final CropService service;

  const CropDetailsPage({
    super.key,
    required this.cropId,
    required this.service,
  });

  @override
  State<CropDetailsPage> createState() =>
      _CropDetailsPageState();
}

class _CropDetailsPageState extends State<CropDetailsPage> {

  CropDetailsModel? _details;

  bool _isLoading = true;

  bool _isBusy = false;

  String? _error;

  Future<Uint8List>? _coverImageFuture;

  int? _coverImageId;

  final HarvestService _harvestService = HarvestService(
    ApiClient(),
    TokenStorage(),
  );

  @override
  void initState() {
    super.initState();

    _loadDetails();
  }

  // --------------------------------
  // Retrieve crop details
  // --------------------------------

  Future<void> _loadDetails() async {

    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {

      final details = await widget.service.getcrop(
        cropId: widget.cropId,
      );

      if (!mounted) return;

      final coverId = details.coverImage?.id;

      // Cache the image request so ordinary widget
      // rebuilds do not repeatedly download it.

      if (coverId != _coverImageId) {

        _coverImageId = coverId;

        _coverImageFuture = coverId == null
            ? null
            : widget.service.viewImage(
                imageId: coverId,
              );
      }

      setState(() {
        _details = details;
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

  Future<void> _openHarvestPage(int cropId) async {
    if (_isBusy || !mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HarvestPage(
          cropId: cropId,
          service: _harvestService,
        ),
      ),
    );

    if (!mounted) return;
    await _loadDetails();
  }

  Future<void> _openCultivationUpdates() async {

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CultivationUpdatesPage(
          cropId: widget.cropId,
          service: widget.service,
        ),
      ),
    );

    if (!mounted) return;

    await _loadDetails();
  }
  // --------------------------------
  // Management permissions
  // --------------------------------

  bool get _canEdit =>
      _details?.isEditable == true;

  bool get _canDeactivate {

    final details = _details;

    if (details == null ||
        !details.crop.isActive ||
        !details.isEditable) {
      return false;
    }

    final verification =
        details.listing?.verificationStatus ??
        'draft';

    final listingStatus =
        details.listing?.listingStatus ??
        'unpublished';

    return
        ['draft', 'rejected'].contains(verification) &&
        listingStatus == 'unpublished' &&
        (details.listing?.soldShares ?? 0) == 0 &&
        (details.listing?.reservedShares ?? 0) == 0;
  }

  bool get _canPause {

    final details = _details;

    if (details == null ||
        !details.crop.isActive) {
      return false;
    }

    final listing = details.listing;

    return listing != null &&
        listing.verificationStatus == 'approved' &&
        listing.listingStatus == 'published';
  }

  bool get _canResume => _details?.canResume == true;

  // --------------------------------
  // Common confirmation dialog
  // --------------------------------

  Future<bool> _confirm({
    required String title,
    required String message,
    required String action,
    bool destructive = false,
  }) async {

    final result = await showDialog<bool>(
      context: context,

      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),

          content: Text(message),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },

              child: const Text('Cancel'),
            ),

            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },

              style: FilledButton.styleFrom(
                backgroundColor: destructive
                    ? Colors.red.shade700
                    : cropPrimaryColor,
              ),

              child: Text(action),
            ),
          ],
        );
      },
    );

    return result == true;
  }

  // --------------------------------
  // Common API operation handler
  // --------------------------------

  Future<void> _performAction({
    required Future<void> Function() operation,
    required String successMessage,
  }) async {

    if (_isBusy || !mounted) return;

    setState(() {
      _isBusy = true;
    });

    try {

      await operation();

      if (!mounted) return;

      showCropMessage(
        context,
        successMessage,
      );

      await _loadDetails();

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
          _isBusy = false;
        });
      }
    }
  }

  // --------------------------------
  // Edit or continue draft
  // --------------------------------

  Future<void> _editCrop() async {

    if (_isBusy || !_canEdit) return;

    await Navigator.push<bool>(
      context,

      MaterialPageRoute(
        builder: (_) => CropRegistrationPage(
          service: widget.service,

          initialDetails: _details!,
        ),
      ),
    );

    if (!mounted) return;

    await _loadDetails();
  }

  // --------------------------------
  // Pause listing
  // --------------------------------

  Future<void> _pauseListing() async {

    if (_isBusy || !_canPause) return;

    final confirmed = await _confirm(
      title: 'Pause Listing?',

      message:
          'New customers will not be able to purchase '
          'shares while this listing is paused.\n\n'
          'Existing customer orders will not be '
          'cancelled.',

      action: 'Pause Listing',
    );

    if (!mounted || !confirmed) return;

    await _performAction(
      operation: () async {

        await widget.service.pauseListing(
          cropId: widget.cropId,
        );
      },

      successMessage: 'Listing paused successfully',
    );
  }

  // --------------------------------
  // Resume listing
  // --------------------------------

  Future<void> _resumeListing() async {

    if (_isBusy || !_canResume) return;

    final confirmed = await _confirm(
      title: 'Resume Listing?',

      message:
          'This listing will become available for '
          'new purchases again if all marketplace '
          'requirements are satisfied.',

      action: 'Resume Listing',
    );

    if (!mounted || !confirmed) return;

    await _performAction(
      operation: () async {

        await widget.service.resumeListing(
          cropId: widget.cropId,
        );
      },

      successMessage: 'Listing resumed successfully',
    );
  }

  // --------------------------------
  // Deactivate crop
  // --------------------------------

  Future<void> _deactivateCrop() async {

    if (_isBusy || !_canDeactivate) return;

    final confirmed = await _confirm(
      title: 'Deactivate Crop?',

      message:
          'This crop will be removed from your '
          'active crop list.\n\n'
          'Its historical records will remain in '
          'the database, but it cannot be continued '
          'through the registration form.',

      action: 'Deactivate',

      destructive: true,
    );

    if (!mounted || !confirmed) return;

    await _performAction(
      operation: () async {

        await widget.service.deactivateCrop(
          cropId: widget.cropId,
        );
      },

      successMessage: 'Crop deactivated successfully',
    );
  }

  // --------------------------------
  // View authenticated image
  // --------------------------------

  Future<void> _viewImage(int imageId) async {

    if (_isBusy) return;

    setState(() {
      _isBusy = true;
    });

    try {

      await openCropImage(
        context: context,
        service: widget.service,
        imageId: imageId,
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
          _isBusy = false;
        });
      }
    }
  }


Future<void> _reportDisaster() async {
  if (_isBusy || !mounted) return;
  final descriptionController =
      TextEditingController();

  final lossController =
      TextEditingController();

  String disasterType = 'flood';

  final formKey = GlobalKey<FormState>();

  Map<String, dynamic>? report;

  try {
    report = await showDialog<Map<String, dynamic>>(
      context: context,

      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Report Crop Disaster'),

              content: SingleChildScrollView(
                child: Form(
                  key: formKey,

                  child: Column(
                    mainAxisSize: MainAxisSize.min,

                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: disasterType,

                        decoration: const InputDecoration(
                          labelText: 'Disaster type',
                        ),

                        items: const [
                          DropdownMenuItem(
                            value: 'flood',
                            child: Text('Flood'),
                          ),
                          DropdownMenuItem(
                            value: 'drought',
                            child: Text('Drought'),
                          ),
                          DropdownMenuItem(
                            value: 'cyclone',
                            child: Text('Cyclone'),
                          ),
                          DropdownMenuItem(
                            value: 'pest_attack',
                            child: Text('Pest attack'),
                          ),
                          DropdownMenuItem(
                            value: 'crop_disease',
                            child: Text('Crop disease'),
                          ),
                          DropdownMenuItem(
                            value: 'other',
                            child: Text('Other'),
                          ),
                        ],

                        onChanged: (value) {
                          setDialogState(() {
                            disasterType = value!;
                          });
                        },
                      ),

                      const SizedBox(height: 16),

                      TextFormField(
                        controller: lossController,

                        keyboardType: TextInputType.number,

                        decoration: const InputDecoration(
                          labelText: 'Estimated loss (₹)',
                        ),

                        validator: (value) {
                          final amount =
                              int.tryParse(value ?? '');

                          if (amount == null ||
                              amount <= 0 ||
                              amount > 100000000) {
                            return 'Enter a valid whole rupee amount';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      TextFormField(
                        controller: descriptionController,

                        maxLines: 4,
                        maxLength: 2000,

                        decoration: const InputDecoration(
                          labelText: 'Describe crop damage',
                          border: OutlineInputBorder(),
                        ),

                        validator: (value) {
                          if ((value?.trim().length ?? 0) < 10) {
                            return 'Provide a detailed description';
                          }

                          return null;
                        },
                      ),

                      const Text(
                        'Reporting a disaster will freeze '
                        'new purchases until verification.',
                      ),
                    ],
                  ),
                ),
              ),

              actions: [
                TextButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext),

                  child: const Text('Cancel'),
                ),

                FilledButton(
                  onPressed: () {
                    if (!formKey.currentState!.validate()) {
                      return;
                    }

                    Navigator.pop(dialogContext, {
                      'crop_id': widget.cropId,

                      'disaster_type': disasterType,

                      'description':
                          descriptionController.text.trim(),

                      'estimated_loss_paise':
                          int.parse(lossController.text.trim()) *
                              100,
                    });
                  },

                  child: const Text('Submit Report'),
                ),
              ],
            );
          },
        );
      },
    );

  } finally {
    descriptionController.dispose();
    lossController.dispose();
  }

  if (report == null || !mounted) return;
  final payload = report;

  await _performAction(
    operation: () async {
      final token = await TokenStorage().getToken();
      if (token == null || token.isEmpty) {
        throw Exception('Please log in again');
      }
      await ApiClient().post(
        ApiConstants.reportDisaster,
        token: token,
        body: payload,
      );
    },
    successMessage: 'Disaster reported. Awaiting verification.',
  );
}


  // --------------------------------
  // Reusable information section
  // --------------------------------

  Widget _section({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,

      margin: const EdgeInsets.only(bottom: 16),

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(16),

        border: Border.all(
          color: Colors.grey.shade200,
        ),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            title,

            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: cropPrimaryColor,
            ),
          ),

          const Divider(),

          ...children,
        ],
      ),
    );
  }

  Widget _detail(
    String label,
    String value,
  ) {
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

              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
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
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------
  // Status indicators
  // --------------------------------

  Widget _statusChip(
    String status,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 7,
      ),

      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),

        borderRadius: BorderRadius.circular(20),
      ),

      child: Text(
        cropDisplayLabel(status),

        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {

      case 'approved':
      case 'published':
      case 'cultivating':
      case 'completed':
        return Colors.green.shade700;

      case 'pending':
      case 'paused':
      case 'harvest_ready':
        return Colors.orange.shade800;

      case 'rejected':
      case 'failed':
      case 'cancelled':
        return Colors.red.shade700;

      default:
        return Colors.blueGrey;
    }
  }

  // --------------------------------
  // Crop cover photograph
  // --------------------------------

  Widget _imagePlaceholder() {
    return Container(
      height: 210,
      width: double.infinity,

      color: cropPrimaryColor.withValues(
        alpha: 0.08,
      ),

      child: const Center(
        child: Icon(
          Icons.grass,
          size: 65,
          color: cropPrimaryColor,
        ),
      ),
    );
  }

  Widget _buildCoverImage() {

    if (_coverImageFuture == null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),

        child: _imagePlaceholder(),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),

      child: FutureBuilder<Uint8List>(
        future: _coverImageFuture,

        builder: (context, snapshot) {

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const SizedBox(
              height: 210,

              child: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }

          if (snapshot.hasError ||
              !snapshot.hasData) {

            return SizedBox(
              height: 210,

              child: Column(
                mainAxisAlignment:
                    MainAxisAlignment.center,

                children: [
                  const Icon(
                    Icons.broken_image_outlined,
                    size: 40,
                  ),

                  TextButton(
                    onPressed: _isBusy
                        ? null
                        : () {
                            setState(() {
                              _coverImageFuture =
                                  widget.service.viewImage(
                                imageId: _coverImageId!,
                              );
                            });
                          },

                    child: const Text('Retry Image'),
                  ),
                ],
              ),
            );
          }

          return InkWell(
            onTap: _isBusy
                ? null
                : () => _viewImage(_coverImageId!),

            child: Image.memory(
              snapshot.data!,

              width: double.infinity,

              height: 210,

              fit: BoxFit.cover,

              errorBuilder: (_, error, stackTrace) {
                return _imagePlaceholder();
              },
            ),
          );
        },
      ),
    );
  }

  // --------------------------------
  // Header
  // --------------------------------

  Widget _buildHeader() {

    final crop = _details!.crop;

    final verification =
        _details!.listing?.verificationStatus ??
        'draft';

    final listingStatus =
        _details!.listing?.listingStatus ??
        'unpublished';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        _buildCoverImage(),

        const SizedBox(height: 18),

        Text(
          crop.cropName,

          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: cropPrimaryColor,
          ),
        ),

        if (crop.cropVariety != null)
          Text(
            crop.cropVariety!,

            style: const TextStyle(
              fontSize: 16,
              color: Colors.grey,
            ),
          ),

        const SizedBox(height: 8),

        Row(
          children: [
            const Icon(
              Icons.location_on_outlined,
              size: 18,
              color: cropPrimaryColor,
            ),

            const SizedBox(width: 5),

            Expanded(
              child: Text(crop.farmName),
            ),
          ],
        ),

        const SizedBox(height: 12),

        Wrap(
          spacing: 8,
          runSpacing: 8,

          children: [
            _statusChip(
              verification,
              _statusColor(verification),
            ),

            _statusChip(
              listingStatus,
              _statusColor(listingStatus),
            ),

            _statusChip(
              crop.cultivationStatus,
              _statusColor(crop.cultivationStatus),
            ),

            if (!crop.isActive)
              _statusChip(
                'inactive',
                Colors.red.shade700,
              ),
          ],
        ),

        const SizedBox(height: 20),
      ],
    );
  }

  // --------------------------------
  // Verification remarks
  // --------------------------------

  Widget _buildReviewRemarks() {

    final listing = _details!.listing;

    if (listing == null ||
        listing.reviewRemarks == null ||
        listing.reviewRemarks!.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    final rejected =
        listing.verificationStatus == 'rejected';

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(16),

      margin: const EdgeInsets.only(bottom: 16),

      decoration: BoxDecoration(
        color: rejected
            ? Colors.red.shade50
            : Colors.green.shade50,

        borderRadius: BorderRadius.circular(14),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            rejected
                ? 'Rejection Remarks'
                : 'Verification Remarks',

            style: TextStyle(
              fontWeight: FontWeight.bold,

              color: rejected
                  ? Colors.red.shade800
                  : cropPrimaryColor,
            ),
          ),

          const SizedBox(height: 8),

          Text(listing.reviewRemarks!),

          if (rejected && _canEdit) ...[
            const SizedBox(height: 10),

            const Text(
              'Correct the mentioned issues and '
              'resubmit the crop for verification.',
            ),
          ],
        ],
      ),
    );
  }

  // --------------------------------
  // Crop information
  // --------------------------------

  Widget _buildCropInformation() {

    final crop = _details!.crop;

    return _section(
      title: 'Crop Information',

      children: [
        _detail('Farm', crop.farmName),

        _detail('Crop Name', crop.cropName),

        _detail(
          'Crop Variety',
          crop.cropVariety ?? 'Not specified',
        ),

        _detail(
          'Category',
          cropDisplayLabel(crop.cropCategory),
        ),

        _detail(
          'Cultivation Area',
          crop.formattedArea,
        ),

        _detail(
          'Farming Method',
          cropDisplayLabel(crop.farmingMethod),
        ),

        _detail(
          'Irrigation Type',
          crop.irrigationType ?? 'Not specified',
        ),

        if (crop.description != null &&
            crop.description!.trim().isNotEmpty) ...[

          const Divider(),

          const Text(
            'Description',

            style: TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          Text(crop.description!),
        ],
      ],
    );
  }

  Widget _buildCultivationInformation() {

    final crop = _details!.crop;

    return _section(
      title: 'Cultivation & Harvest',

      children: [
        _detail(
          'Cultivation Status',
          cropDisplayLabel(crop.cultivationStatus),
        ),

        _detail(
          'Cultivation Start',
          crop.cultivationStartDate,
        ),

        _detail(
          'Expected Harvest',
          crop.expectedHarvestDate,
        ),

        _detail(
          'Expected Yield',
          '${crop.expectedYieldKg} kg',
        ),

        _detail(
          'Actual Yield',
          crop.actualYieldKg == null
              ? 'Not verified yet'
              : '${crop.actualYieldKg} kg',
        ),

        if (
          crop.cultivationStatus == 'harvest_ready' ||
          crop.cultivationStatus == 'harvested' ||
          crop.cultivationStatus == 'completed'
        ) ...[
          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            height: 50,

            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF214D35),
              ),

              onPressed: _isBusy
                  ? null
                  : () => _openHarvestPage(widget.cropId),

              icon: const Icon(Icons.agriculture),

              label: const Text('Harvest Management'),
            ),
          ),
        ],
      ],
    );
  }

  // --------------------------------
  // Listing information
  // --------------------------------

  Widget _buildListingInformation() {

    final listing = _details!.listing;

    if (listing == null) {
      return _section(
        title: 'Share Configuration',

        children: [
          const Text(
            'Share configuration has not been '
            'completed yet.',
          ),

          if (_canEdit)
            TextButton(
              onPressed: _isBusy
                  ? null
                  : _editCrop,

              child: const Text(
                'Continue Registration',
              ),
            ),
        ],
      );
    }

    return Column(
      children: [
        ShareSummaryCard(
          listing: listing,

          expectedYieldKg:
              _details!.crop.expectedYieldKg,
        ),

        const SizedBox(height: 16),

        _section(
          title: 'Listing Information',

          children: [
            _detail(
              'Listing Title',
              listing.listingTitle,
            ),

            _detail(
              'Purchase Deadline (IST)',
              listing.purchaseDeadline,
            ),

            _detail(
              'Verification',
              cropDisplayLabel(
                listing.verificationStatus,
              ),
            ),

            _detail(
              'Listing Status',
              cropDisplayLabel(
                listing.listingStatus,
              ),
            ),

            _detail(
              'Total Shares',
              '${listing.totalShares}',
            ),

            _detail(
              'Sold Shares',
              '${listing.soldShares}',
            ),

            _detail(
              'Reserved Shares',
              '${listing.reservedShares}',
            ),

            _detail(
              'Available Shares',
              '${listing.availableShares}',
            ),

            const Divider(),

            const Text(
              'Expected quantities are estimates. '
              'Final allocation depends on actual '
              'verified harvest production.',

              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // --------------------------------
  // Crop photographs
  // --------------------------------

  Widget _buildPhotographs() {

    final images = _details!.images;

    return _section(
      title: 'Crop Photographs (${images.length})',

      children: [
        if (images.isEmpty)
          const Padding(
            padding: EdgeInsets.all(12),

            child: Text(
              'No photographs uploaded',
            ),
          ),

        ...images.map(
          (image) => ListTile(
            contentPadding: EdgeInsets.zero,

            leading: Container(
              width: 42,
              height: 42,

              decoration: BoxDecoration(
                color: cropPrimaryColor.withValues(
                  alpha: 0.08,
                ),

                borderRadius:
                    BorderRadius.circular(8),
              ),

              child: const Icon(
                Icons.image_outlined,
                color: cropPrimaryColor,
              ),
            ),

            title: Text(
              image.originalName,

              maxLines: 1,

              overflow: TextOverflow.ellipsis,
            ),

            subtitle: Text(image.formattedSize),

            trailing: const Icon(
              Icons.visibility_outlined,
              color: cropPrimaryColor,
            ),

            onTap: _isBusy
                ? null
                : () => _viewImage(image.id),
          ),
        ),
      ],
    );
  }

  // --------------------------------
  // Cultivation updates summary
  // --------------------------------

  Widget _buildCultivationUpdates() {

  final details = _details!;

  final canManage =
      details.crop.canAddUpdate ||
      details.crop.canStartCultivation ||
      details.crop.canMarkHarvestReady;

  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),

    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
    ),

    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        const Row(
          children: [

            Icon(
              Icons.timeline,
              color: cropPrimaryColor,
            ),

            SizedBox(width: 10),

            Text(
              'Cultivation Updates',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: cropPrimaryColor,
              ),
            ),

          ],
        ),

        const SizedBox(height: 16),

        Text(
          '${details.totalUpdates} published updates',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          canManage
              ? 'Manage cultivation activities, photographs '
                'and crop progress.'
              : 'View the cultivation history of this crop. '
                'New updates require an eligible approved crop.',
        ),

        const SizedBox(height: 16),

        SizedBox(
          width: double.infinity,

          child: OutlinedButton.icon(
            onPressed: _isBusy
                ? null
                : _openCultivationUpdates,

            icon: const Icon(Icons.timeline),

            label: Text(
              canManage
                  ? 'Manage Cultivation'
                  : 'View Cultivation Timeline',
            ),
          ),
        ),

      ],
    ),
  );
}
  // --------------------------------
  // Management action buttons
  // --------------------------------

  Widget _actionButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
    bool destructive = false,
    bool filled = false,
  }) {

    final color = destructive
        ? Colors.red.shade700
        : cropPrimaryColor;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),

      child: SizedBox(
        width: double.infinity,

        child: filled
            ? FilledButton.icon(
                onPressed:
                    _isBusy ? null : onPressed,

                icon: Icon(icon),

                label: Text(label),

                style: FilledButton.styleFrom(
                  backgroundColor: color,

                  padding:
                      const EdgeInsets.symmetric(
                    vertical: 15,
                  ),
                ),
              )

            : OutlinedButton.icon(
                onPressed:
                    _isBusy ? null : onPressed,

                icon: Icon(icon),

                label: Text(label),

                style: OutlinedButton.styleFrom(
                  foregroundColor: color,

                  side: BorderSide(color: color),

                  padding:
                      const EdgeInsets.symmetric(
                    vertical: 15,
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildActions() {

    final verification =
        _details!.listing?.verificationStatus ??
        'draft';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [

        if (_canEdit)
          _actionButton(
            label: verification == 'rejected'
                ? 'Correct & Resubmit'
                : 'Continue Registration',

            icon: Icons.edit_outlined,

            onPressed: _editCrop,

            filled: true,
          ),

        if (_canPause)
          _actionButton(
            label: 'Pause Listing',

            icon: Icons.pause_circle_outline,

            onPressed: _pauseListing,
          ),

        if (_canResume)
          _actionButton(
            label: 'Resume Listing',

            icon: Icons.play_circle_outline,

            onPressed: _resumeListing,

            filled: true,
          ),

        if (_canDeactivate)
          _actionButton(
            label: 'Deactivate Crop',

            icon: Icons.remove_circle_outline,

            onPressed: _deactivateCrop,

            destructive: true,
          ),

        if (_details!.crop.isActive &&
            verification == 'approved' &&
            ['planned', 'cultivating', 'harvest_ready']
                .contains(_details!.crop.cultivationStatus))
          _actionButton(
            label: 'Report Crop Disaster',
            icon: Icons.warning_amber_outlined,
            onPressed: _reportDisaster,
            destructive: true,
          ),

        if (verification == 'pending')
          Container(
            width: double.infinity,

            padding: const EdgeInsets.all(16),

            decoration: BoxDecoration(
              color: Colors.orange.shade50,

              borderRadius:
                  BorderRadius.circular(12),
            ),

            child: const Text(
              'Your crop is currently under '
              'verification. Editing will remain '
              'disabled until the review is completed.',
            ),
          ),

        if (!_details!.crop.isActive)
          Container(
            width: double.infinity,

            padding: const EdgeInsets.all(16),

            decoration: BoxDecoration(
              color: Colors.grey.shade200,

              borderRadius:
                  BorderRadius.circular(12),
            ),

            child: const Text(
              'This crop is inactive. Its information '
              'is available for historical reference.',
            ),
          ),

      ],
    );
  }

  // --------------------------------
  // Main body
  // --------------------------------

  Widget _buildBody() {

    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: cropPrimaryColor,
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
                color: Colors.red,
                size: 45,
              ),

              const SizedBox(height: 12),

              Text(
                _error ?? 'Crop details unavailable',

                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 16),

              OutlinedButton(
                onPressed: _loadDetails,

                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        if (!_isBusy) {
          await _loadDetails();
        }
      },

      color: cropPrimaryColor,

      child: ListView(
        padding: const EdgeInsets.all(16),

        physics:
            const AlwaysScrollableScrollPhysics(),

        children: [
          _buildHeader(),

          _buildReviewRemarks(),

          _buildListingInformation(),

          _buildCropInformation(),

          _buildCultivationInformation(),

          _buildPhotographs(),

          _buildCultivationUpdates(),

          _buildActions(),

          const SizedBox(height: 20),

        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    return PopScope(
      canPop: !_isBusy,

      child: Scaffold(
        backgroundColor: cropBackgroundColor,

        appBar: AppBar(
          title: const Text('Crop Details'),

          backgroundColor: Colors.white,

          foregroundColor: cropPrimaryColor,

          automaticallyImplyLeading: !_isBusy,

          elevation: 0,

          actions: [
            IconButton(
              onPressed: _isBusy || _isLoading
                  ? null
                  : _loadDetails,

              icon: const Icon(Icons.refresh),
            ),
          ],
        ),

        body: SafeArea(
          child: Column(
            children: [

              if (_isBusy)
                const LinearProgressIndicator(
                  color: cropPrimaryColor,
                ),

              Expanded(
                child: _buildBody(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}