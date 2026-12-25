import 'package:flutter/material.dart';

import '../../models/cultivation_update_model.dart';

class CultivationUpdateCard extends StatelessWidget {

  final CultivationUpdateModel update;

  final VoidCallback? onViewImage;

  const CultivationUpdateCard({
    super.key,
    required this.update,
    this.onViewImage,
  });

  static const primaryColor = Color(0xFF214D35);

  IconData get updateIcon {

    switch (update.updateType){

      case 'planting':
        return Icons.grass;

      case 'irrigation':
        return Icons.water_drop_outlined;

      case 'fertilization':
        return Icons.science_outlined;

      case 'pest_control':
        return Icons.bug_report_outlined;

      case 'growth':
        return Icons.eco_outlined;

      case 'flowering':
        return Icons.local_florist_outlined;

      case 'harvest_preparation':
        return Icons.agriculture_outlined;

      case 'issue':
        return Icons.warning_amber_rounded;

      case 'status_change':
        return Icons.sync;

      default:
        return Icons.article_outlined;
    }
  }

  @override
  Widget build(BuildContext context){

    final color = update.updateType == 'issue' ? Colors.orange.shade600 : primaryColor;

    return Card(
      elevation: 0,

      color: Colors.white,

      margin: const EdgeInsets.only(bottom: 14),

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadiusGeometry.circular(16),

        side: BorderSide(
          color: Colors.grey.shade200,
        ),
      ),

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment:  CrossAxisAlignment.start,

          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,

                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),

                  child: Icon(
                    updateIcon,
                    color: color,
                  ),
                ),

                const SizedBox(width: 12,),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Text(
                        update.typeLabel,
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),

                      const SizedBox(height: 4,),

                      Text(
                        update.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12,),

            Text(
              update.description,
              style: TextStyle(
                color: Colors.grey.shade800,
                height: 1.5,
              ),
            ),

            if (update.progressPercentage != null) ...[

              const SizedBox(height: 16),

              Row(
                children: [

                  const Text(
                    'Reported Progress',
                  ),

                  const Spacer(),

                  Text(
                    '${update.progressPercentage}%',

                    style: const TextStyle(
                      color: primaryColor,

                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              ClipRRect(
                borderRadius:
                    BorderRadius.circular(10),

                child: LinearProgressIndicator(
                  value:
                      (update.progressPercentage! / 100)
                          .clamp(0.0, 1.0)
                          .toDouble(),

                  minHeight: 7,

                  color: primaryColor,

                  backgroundColor:
                      Colors.grey.shade200,
                ),
              ),
            ],

            if (update.hasImage) ...[

              const SizedBox(height: 10),

              OutlinedButton.icon(
                onPressed: onViewImage,

                icon: const Icon(
                  Icons.image_outlined,
                ),

                label: const Text(
                  'View Cultivation Image',
                ),

                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryColor,
                ),
              ),
            ],

            if (update.createdAt != null) ...[

              const SizedBox(height: 10),

              Text(
                update.createdAt!,

                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.grey,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}