import 'package:flutter/material.dart';

import '../../models/crop_listing_model.dart';

class ShareSummaryCard extends StatelessWidget {
  final CropListingModel listing;

  final double expectedYieldKg;

  const ShareSummaryCard({
    super.key,
    required this.listing,
    required this.expectedYieldKg,
  });

  static const primaryColor =
      Color(0xFF214D35);

  Widget _stat(
    String label,
    String value,
  ) {
    return Expanded(
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          Text(
            label,

            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            value,

            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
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
        vertical: 6,
      ),

      child: Row(
        children: [

          Expanded(
            child: Text(
              label,

              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
              ),
            ),
          ),

          const SizedBox(width: 8),

          Flexible(
            child: Text(
              value,

              textAlign: TextAlign.end,

              style: const TextStyle(
                color: Colors.white,

                fontWeight:
                    FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    final quantity =
        listing.expectedQuantityPerShare(
      expectedYieldKg,
    );

    return Container(
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: primaryColor,

        borderRadius: BorderRadius.circular(20),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          const Text(
            'TOTAL LISTING VALUE',

            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            '₹${listing.totalListingValue.toStringAsFixed(2)}',

            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          const Divider(color: Colors.white24),

          const SizedBox(height: 12),

          Row(
            children: [

              _stat(
                'Total Shares',
                '${listing.totalShares}',
              ),

              _stat(
                'Sold',
                '${listing.soldShares}',
              ),

              _stat(
                'Available',
                '${listing.availableShares}',
              ),
            ],
          ),

          const SizedBox(height: 16),

          ClipRRect(
            borderRadius: BorderRadius.circular(10),

            child: SizedBox(
              height: 10,

              child: Row(
                children: [

                  if (listing.soldShares > 0)
                    Expanded(
                      flex: listing.soldShares,

                      child: Container(
                        color: const Color(
                          0xFFA6CE91,
                        ),
                      ),
                    ),

                  if (listing.reservedShares > 0)
                    Expanded(
                      flex: listing.reservedShares,

                      child: Container(
                        color: const Color(
                          0xFFE7B95C,
                        ),
                      ),
                    ),

                  if (listing.availableShares > 0)
                    Expanded(
                      flex: listing.availableShares,

                      child: Container(
                        color: Colors.white24,
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),

          _detail(
            'Reserved Shares',
            '${listing.reservedShares}',
          ),

          const Divider(color: Colors.white24),

          _detail(
            'Price per Share',

            '₹${listing.pricePerShare.toStringAsFixed(2)}',
          ),

          _detail(
            'Expected Quantity per Share',

            '${quantity.toStringAsFixed(2)} kg',
          ),

          _detail(
            'Sold Share Value',

            '₹${listing.soldValue.toStringAsFixed(2)}',
          ),

          _detail(
            'Purchase Deadline',

            listing.purchaseDeadline,
          ),

          const SizedBox(height: 8),

          const Text(
            'Expected harvest quantities may vary '
            'from actual verified production.',

            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}