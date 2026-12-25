import 'package:flutter/material.dart';

import '../../models/farm_model.dart';
import 'farm_status_badge.dart';

class FarmCard extends StatelessWidget {

  final FarmModel farm;

  final VoidCallback onTap;

  const FarmCard({

    super.key,
    required this.farm,
    required this.onTap,
  });

  static const Color green = Color(0xFF214D35);

  @override
  Widget build(BuildContext context){

    return Card(

      color: Colors.white,

      elevation: 0,

      margin: const EdgeInsets.only(bottom: 16),

      shape:  RoundedRectangleBorder(

        borderRadius: BorderRadiusGeometry.circular(18),

        side: BorderSide(
          color: Colors.grey.shade200,
        ),
      ),

      clipBehavior: Clip.antiAlias,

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
                    width: 54,
                    height: 54,

                    decoration:  BoxDecoration(
                      color: const Color(0xFFE8EFE4),
                      borderRadius: BorderRadius.circular(14),
                    ),

                    child: const Icon(
                      Icons.grass_rounded,
                      color: green,
                      size: 30,
                    ),
                  ),

                  const SizedBox(width: 12,),

                  Expanded(
                    child: Column(
                      crossAxisAlignment:  CrossAxisAlignment.start,

                      children: [
                        Text(
                          farm.farmName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: green,
                          ),
                        ),

                        const SizedBox(height: 5,),

                        Text(
                          '${farm.fromattedArea} · '
                          '${farm.ownershipType}',

                          style: TextStyle(

                            fontSize: 13,

                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    )
                  )
                ],
              ),

              const SizedBox(height: 14,),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 17,
                    color: Colors.grey.shade600,
                  ),

                  const SizedBox(width: 5,),

                  Expanded(
                    child: Text(
                      farm.location,

                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    )
                  )
                ],
              ),

              const SizedBox(height: 12,),

              FarmStatusBadge(status: farm.verificationStatus, isActive: farm.isActive),

              const SizedBox(height: 8,),

              const Divider(),

              const Row(
                children: [

                  Text(

                    'View Farm Details',

                    style: TextStyle(

                      color: green,

                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  Spacer(),

                  Icon(

                    Icons.arrow_forward_rounded,

                    color: green,

                    size: 20,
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