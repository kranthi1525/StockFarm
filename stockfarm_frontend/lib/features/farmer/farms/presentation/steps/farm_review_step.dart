import 'package:flutter/material.dart';

import '../../models/farm_details_model.dart';

class FarmReviewStep extends StatelessWidget {

  final FarmDetailsModel details;
  final bool isSubmitting;
  final Future<void> Function() onSubmit;

  const FarmReviewStep({
    super.key,
    required this.details,
    required this.isSubmitting,
    required this.onSubmit,
  });

  static const green = Color(0xFF214D35);

  Widget _row(String label, String value){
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

  Widget _section(
    String title,
    List<Widget> children,
  ) {

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              title,
              style: const TextStyle(
                color: green,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Divider(),

            ...children,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context){

    final farm = details.farm;

    return Column(
      crossAxisAlignment:  CrossAxisAlignment.start,
      children: [
        const Text(
          'Review Farm Information',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: green,
          ),
        ),

        const SizedBox(height: 8,),

        const Text('Verify you information before submision.'),

        const SizedBox(height: 20,),

        _section(
          'Farm Information', 
          [
            _row('Farm Name', farm.farmName),
            _row('Description', farm.description ?? 'Not Provided'),
            _row('Land Area', farm.fromattedArea),
            _row('Ownership', farm.ownershipType),
            _row('Soil Type',farm.soilType ?? 'Not provided',),
            _row('Irrigation',farm.irrigationType ?? 'Not provided',),
          ],
        ),

        _section(
          'Location',
          [
            _row('Village', farm.village),
            _row('District', farm.district),
            _row('State', farm.state),
            _row('PIN Code', farm.pincode),
            _row('Latitude',farm.latitude?.toString() ?? 'Not provided',),
            _row('Longitude',farm.longitude?.toString() ?? 'Not provided',),
          ],
        ),

        _section(
          'Uploaded Documents',
          details.documents.map((document){
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.check_circle,
                color: green,
              ),
              title : Text(document.documentTitle),
              subtitle: Text(document.originalName),
            );
          }).toList(),
        ),

        if (details.missingDocuments.isNotEmpty)
          Text(
            'Missing: '
            '${details.missingDocuments.join(', ')}',
            style: const TextStyle(
              color: Colors.red,
            ),
          ),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.orange.shade50,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            'Once submitted, your farm information '
            'and documents cannot be edited until '
            'the verification review is completed.',
          ),
        ),

        const SizedBox(height: 20),

        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed:
                isSubmitting || !details.canSubmit
                    ? null
                    : () async {
                        final confirmed =
                            await showDialog<bool>(
                          context: context,
                          builder: (context) {
                            return AlertDialog(
                              title: const Text(
                                'Submit Farm?',
                              ),
                              content: const Text(
                                'Confirm that the farm '
                                'information and uploaded '
                                'documents are correct.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(
                                    context,
                                    false,
                                  ),
                                  child: const Text(
                                    'Cancel',
                                  ),
                                ),
                                ElevatedButton(
                                  onPressed: () =>
                                      Navigator.pop(
                                    context,
                                    true,
                                  ),
                                  child: const Text(
                                    'Submit',
                                  ),
                                ),
                              ],
                            );
                          },
                        );

                        if (confirmed == true &&
                            context.mounted) {
                          await onSubmit();
                        }
                      },
            style: ElevatedButton.styleFrom(
              backgroundColor: green,
              foregroundColor: Colors.white,
            ),
            child: isSubmitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Text(
                    'Submit for Verification',
                  ),
          ),
        ),
      ],
    );
  }
}