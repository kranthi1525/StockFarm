
import 'package:flutter/material.dart';

import '../../models/crop_sales_model.dart';

class CropSalesCard extends StatelessWidget {
  final CropSalesModel crop;
  final VoidCallback onTap;

  const CropSalesCard({
    super.key,
    required this.crop,
    required this.onTap,
  });

  static const primaryColor = Color(0xFF214D35);
  static const soldColor = Color(0xFF398354);
  static const reservedColor = Color(0xFFD9A441);
  static const availableColor = Color(0xFFE5E7EB);

  Widget _shareInfo(
    String label,
    int count,
    Color color,
  ) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),

              const SizedBox(width: 5),

              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.black54,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 5),

          Text(
            '$count',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _info(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 12,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            value,
            style: const TextStyle(
              color: primaryColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShareBar() {
    if (crop.totalShares <= 0 ||
        crop.soldShares < 0 ||
        crop.reservedShares < 0 ||
        crop.availableShares < 0 ||
        crop.soldShares +
                crop.reservedShares +
                crop.availableShares !=
            crop.totalShares) {
      return const Text(
        'Share distribution unavailable',
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),

      child: SizedBox(
        height: 10,

        child: Row(
          children: [
            if (crop.soldShares > 0)
              Expanded(
                flex: crop.soldShares,
                child: Container(color: soldColor),
              ),

            if (crop.reservedShares > 0)
              Expanded(
                flex: crop.reservedShares,
                child: Container(color: reservedColor),
              ),

            if (crop.availableShares > 0)
              Expanded(
                flex: crop.availableShares,
                child: Container(color: availableColor),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.grey.shade200,
        ),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,

                decoration: BoxDecoration(
                  color: const Color(0xFFDCEAD5),
                  borderRadius: BorderRadius.circular(12),
                ),

                child: const Icon(
                  Icons.grass,
                  color: primaryColor,
                  size: 30,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      crop.displayName,
                      style: const TextStyle(
                        color: primaryColor,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      crop.farmName,
                      style: const TextStyle(
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      '${crop.listingStatus} · '
                      '${crop.cultivationStatus.replaceAll('_', ' ')}',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const Divider(height: 28),

          Row(
            children: [
              const Text(
                'Share distribution',
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                ),
              ),

              const Spacer(),

              Text('${crop.totalShares} shares'),
            ],
          ),

          const SizedBox(height: 12),

          _buildShareBar(),

          const SizedBox(height: 15),

          Row(
            children: [
              _shareInfo(
                'Sold',
                crop.soldShares,
                soldColor,
              ),

              _shareInfo(
                'Reserved',
                crop.reservedShares,
                reservedColor,
              ),

              _shareInfo(
                'Available',
                crop.availableShares,
                availableColor,
              ),
            ],
          ),

          const Divider(height: 28),

          Row(
            children: [
              _info(
                'Gross sales',
                crop.formattedGrossSales,
              ),

              _info(
                'Confirmed orders',
                '${crop.confirmedOrders}',
              ),
            ],
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              _info(
                'Price per share',
                crop.formattedPricePerShare,
              ),

              _info(
                'Customers',
                '${crop.totalCustomers}',
              ),
            ],
          ),

          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,

            child: OutlinedButton(
              onPressed: onTap,

              style: OutlinedButton.styleFrom(
                foregroundColor: primaryColor,
                side: const BorderSide(
                  color: primaryColor,
                ),
                minimumSize: const Size(0, 46),
              ),

              child: const Text('View Sales History'),
            ),
          ),
        ],
      ),
    );
  }
}
