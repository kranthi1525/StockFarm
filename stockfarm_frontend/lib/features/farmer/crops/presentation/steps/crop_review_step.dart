import 'package:flutter/material.dart';

import '../../models/crop_details_model.dart';

import '../widgets/crop_form_helpers.dart';
import '../widgets/share_summary_card.dart';

class CropReviewStep extends StatelessWidget {
  final CropDetailsModel details;

  final bool isSubmitting;

  final Future<void> Function() onSubmit;

  const CropReviewStep({
    super.key,
    required this.details,
    required this.isSubmitting,
    required this.onSubmit,
  });

  Widget _detail(
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 7,
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Expanded(
            child: Text(
              label,

              style: TextStyle(
                color: Colors.grey.shade600,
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
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(16),

      margin: const EdgeInsets.only(bottom: 16),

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

  Future<void> _confirmSubmission(
    BuildContext context,
  ) async {

    if (!details.canSubmit || isSubmitting) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,

      builder: (context) {
        return AlertDialog(
          title: const Text(
            'Submit Crop Listing?',
          ),

          content: const Text(
            'Your crop information and share '
            'configuration will be submitted for '
            'administrator verification.\n\n'
            'You will not be able to edit the listing '
            'while verification is pending.\n\n'
            'Customers will only be able to purchase '
            'shares after approval and publication.',
          ),

          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, false),

              child: const Text('Cancel'),
            ),

            FilledButton(
              onPressed: () =>
                  Navigator.pop(context, true),

              style: FilledButton.styleFrom(
                backgroundColor: cropPrimaryColor,
              ),

              child: const Text('Submit'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await onSubmit();
    }
  }

  @override
  Widget build(BuildContext context) {

    final crop = details.crop;

    final listing = details.listing;

    final missing = details.missingRequirements;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        const Text(
          'Review & Submit',

          style: TextStyle(
            color: cropPrimaryColor,
            fontSize: 23,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 8),

        const Text(
          'Review the complete crop listing before '
          'submitting it for approval.',
        ),

        const SizedBox(height: 24),

        _section(
          title: 'Crop Information',

          children: [
            _detail('Farm', crop.farmName),

            _detail('Crop', crop.cropName),

            _detail(
              'Variety',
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
              'Irrigation',
              crop.irrigationType ?? 'Not specified',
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

            if (crop.description != null) ...[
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
        ),

        _section(
          title: 'Crop Photographs',

          children: [
            _detail(
              'Uploaded Images',
              '${details.totalImages}',
            ),

            ...details.images.map(
              (image) => Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 5,
                ),

                child: Row(
                  children: [
                    const Icon(
                      Icons.image_outlined,
                      size: 18,
                      color: cropPrimaryColor,
                    ),

                    const SizedBox(width: 8),

                    Expanded(
                      child: Text(image.originalName),
                    ),

                    const SizedBox(width: 8),

                    Text(
                      image.formattedSize,

                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        if (listing != null) ...[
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
            ],
          ),

          ShareSummaryCard(
            listing: listing,

            expectedYieldKg: crop.expectedYieldKg,
          ),

          const SizedBox(height: 16),
        ],

        Container(
          width: double.infinity,

          padding: const EdgeInsets.all(16),

          decoration: BoxDecoration(
            color: details.canSubmit
                ? cropPrimaryColor.withValues(
                    alpha: 0.08,
                  )
                : Colors.orange.shade50,

            borderRadius: BorderRadius.circular(12),
          ),

          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              Row(
                children: [
                  Icon(
                    details.canSubmit
                        ? Icons.check_circle_outline
                        : Icons.warning_amber_rounded,

                    color: details.canSubmit
                        ? cropPrimaryColor
                        : Colors.orange.shade800,
                  ),

                  const SizedBox(width: 8),

                  Expanded(
                    child: Text(
                      details.canSubmit
                          ? 'Ready for Submission'
                          : 'Submission Requirements',

                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              if (details.canSubmit)
                const Text(
                  'All required information has '
                  'been provided.',
                ),

              ...missing.map(
                (requirement) => Padding(
                  padding: const EdgeInsets.only(
                    bottom: 6,
                  ),

                  child: Text('• $requirement'),
                ),
              ),

              if (!details.isEditable)
                const Text(
                  'This crop is no longer editable.',
                ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        const Text(
          'Submitting this listing does not guarantee '
          'approval. The administrator must verify '
          'the crop and commercial information.',

          style: TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),

        const SizedBox(height: 24),

        SizedBox(
          width: double.infinity,

          child: FilledButton.icon(
            onPressed:
                !details.canSubmit || isSubmitting
                    ? null
                    : () => _confirmSubmission(context),

            style: FilledButton.styleFrom(
              backgroundColor: cropPrimaryColor,

              padding: const EdgeInsets.symmetric(
                vertical: 16,
              ),
            ),

            icon: isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,

                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.send_outlined),

            label: Text(
              isSubmitting
                  ? 'Submitting...'
                  : 'Submit for Approval',
            ),
          ),
        ),
      ],
    );
  }
}