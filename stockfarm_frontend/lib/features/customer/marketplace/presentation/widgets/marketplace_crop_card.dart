import 'package:flutter/material.dart';

import '../../models/marketplace_listing_model.dart';
import '../../services/marketplace_service.dart';

import 'marketplace_image.dart';


class MarketplaceCropCard extends StatelessWidget {
  final MarketplaceListingModel listing;

  final MarketplaceService service;

  final VoidCallback onTap;

  const MarketplaceCropCard({
    super.key,
    required this.listing,
    required this.service,
    required this.onTap,
  });

  static const Color primaryColor =
      Color(0xFF214D35);

  static const Color secondaryColor =
      Color(0xFF82A375);


  Widget _buildImage() {
    return Stack(
      children: [

        MarketplaceImage(
          imageId: listing.coverImageId,
          service: service,
          height: 170,
        ),

        Positioned(
          top: 12,
          right: 12,

          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),

            decoration: BoxDecoration(
              color: Colors.white,

              borderRadius:
                  BorderRadius.circular(20),
            ),

            child: const Row(
              mainAxisSize: MainAxisSize.min,

              children: [

                Icon(
                  Icons.verified,
                  size: 15,
                  color: primaryColor,
                ),

                SizedBox(width: 5),

                Text(
                  'Verified Farm',
                  style: TextStyle(
                    fontSize: 11,
                    color: primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),

              ],
            ),
          ),
        ),

      ],
    );
  }


  Widget _buildPriceInformation() {
    return Row(
      children: [

        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [

              const Text(
                'Price per share',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                listing.formattedPrice,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),

            ],
          ),
        ),

        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [

              const Text(
                'Estimated produce',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                '${listing.formattedQuantity}/share',

                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),

            ],
          ),
        ),

      ],
    );
  }


  Widget _buildShareAvailability() {
    final total = listing.totalShares;

    final sold = total > 0
        ? listing.soldShares / total
        : 0.0;

    final reserved = total > 0
        ? listing.reservedShares / total
        : 0.0;

    final available = total > 0
        ? listing.availableShares / total
        : 0.0;

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [

        ClipRRect(
          borderRadius: BorderRadius.circular(10),

          child: SizedBox(
            height: 7,

            child: Row(
              children: [

                if (sold > 0)
                  Expanded(
                    flex: listing.soldShares,
                    child: Container(
                      color: primaryColor,
                    ),
                  ),

                if (reserved > 0)
                  Expanded(
                    flex: listing.reservedShares,
                    child: Container(
                      color: const Color(0xFFD9AC64),
                    ),
                  ),

                if (available > 0)
                  Expanded(
                    flex: listing.availableShares,
                    child: Container(
                      color: const Color(0xFFDCEAD5),
                    ),
                  ),

              ],
            ),
          ),
        ),

        const SizedBox(height: 8),

        Text(
          '${listing.availableShares} of '
          '${listing.totalShares} shares available',

          style: const TextStyle(
            color: primaryColor,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),

      ],
    );
  }


  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,

      borderRadius: BorderRadius.circular(18),

      clipBehavior: Clip.antiAlias,

      child: InkWell(
        onTap: onTap,

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [

            _buildImage(),

            Padding(
              padding: const EdgeInsets.all(16),

              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [

                  Text(
                    listing.cropCategory.toUpperCase(),

                    style: const TextStyle(
                      color: secondaryColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    listing.displayName,

                    style: const TextStyle(
                      color: primaryColor,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    listing.farmName,

                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Row(
                    children: [

                      const Icon(
                        Icons.location_on_outlined,
                        size: 17,
                        color: Colors.grey,
                      ),

                      const SizedBox(width: 4),

                      Expanded(
                        child: Text(
                          '${listing.village}, '
                          '${listing.state}',

                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                      ),

                    ],
                  ),

                  const Divider(height: 28),

                  _buildPriceInformation(),

                  const SizedBox(height: 16),

                  _buildShareAvailability(),

                  const SizedBox(height: 14),

                  Row(
                    children: [

                      const Icon(
                        Icons.calendar_month_outlined,
                        size: 17,
                        color: primaryColor,
                      ),

                      const SizedBox(width: 6),

                      Expanded(
                        child: Text(
                          'Expected harvest: '
                          '${listing.expectedHarvestDate}',

                          style: const TextStyle(
                            fontSize: 12,
                          ),
                        ),
                      ),

                    ],
                  ),

                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,

                    child: ElevatedButton(
                      onPressed: onTap,

                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,

                        padding:
                            const EdgeInsets.symmetric(
                          vertical: 13,
                        ),

                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(10),
                        ),
                      ),

                      child: const Text(
                        'View Crop Details',
                      ),
                    ),
                  ),

                ],
              ),
            ),

          ],
        ),
      ),
    );
  }
}