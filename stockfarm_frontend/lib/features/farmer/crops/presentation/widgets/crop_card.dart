import 'package:flutter/material.dart';

import '../../models/crop_model.dart';
import 'crop_status_badge.dart';

class CropCard extends StatelessWidget{

  final CropModel crop;
  final VoidCallback onTap;

  const CropCard({
    super.key,
    required this.crop,
    required this.onTap,
  });

  static const primaryColor = Color(0xFF214D35);

  Widget _info(
    String label,
    String value,
  ) {

    return Expanded(
      child:  Column(
        crossAxisAlignment:  CrossAxisAlignment.start,

        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),

          const SizedBox(height: 5,),

          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context){

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(
        bottom: 16,
      ),

      clipBehavior: Clip.antiAlias,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadiusGeometry.circular(18),
        side: BorderSide(
          color: Colors.grey.shade200,
        ),
      ),

      child: InkWell(
        onTap: onTap,

        child: Padding(
          padding: const EdgeInsets.all(16),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Container(
                    width: 58,
                    height: 58,

                    decoration: BoxDecoration(
                      color: primaryColor
                          .withValues(alpha: 0.10),

                      borderRadius:
                          BorderRadius.circular(14),
                    ),

                    child: const Icon(
                      Icons.grass,
                      color: primaryColor,
                      size: 30,
                    ),
                  ),

                  const SizedBox(width: 12,),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [
                        Text(
                          crop.displayName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),

                        const SizedBox(height: 5,),

                        Text(
                          crop.farmName,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 13,
                          ),
                        ),

                        const SizedBox(height: 8,),

                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            CropStatusBadge(status: crop.verificationStatus, isActive: crop.isActive,),

                            if(crop.isActive && crop.isApproved)
                            CropStatusBadge(status: crop.listingStatus,),
                          ],
                        )
                      ],
                    ),
                  ),
                ],
              ),

              const Divider(),
              const SizedBox(height: 8,),

              Row(
                children: [
                  _info(
                    'Cultivation Area', 
                    crop.formattedArea,  
                  ),

                  _info(
                    'Expected Yield',
                    '${crop.expectedYieldKg} kg',
                  ),
                ],
              ),

              const SizedBox(height: 16,),
              
              Row(
                children: [
                  _info(
                    'Expected Harvest',
                    crop.expectedHarvestDate,
                  ),

                  _info(
                    'Cultivation Status',

                    crop.cultivationStatus
                        .replaceAll('_', ' '),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              const Divider(),

              const SizedBox(height: 5),

              const Row(
                children: [
                  Text(
                    'View Crop Details',

                    style: TextStyle(
                      color: primaryColor,

                      fontWeight:
                          FontWeight.w600,
                    ),
                  ),

                  Spacer(),

                  Icon(
                    Icons.arrow_forward,
                    color: primaryColor,
                    size: 18,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}