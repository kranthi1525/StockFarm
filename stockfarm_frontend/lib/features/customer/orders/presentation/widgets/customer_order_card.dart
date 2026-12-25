
import 'package:flutter/material.dart';

import '../../models/order_history_model.dart';

class CustomerOrderCard extends StatelessWidget {
  final OrderHistoryItem item;
  final VoidCallback onTap;

  const CustomerOrderCard({
    super.key,
    required this.item,
    required this.onTap,
  });

  static const primaryColor = Color(0xFF214D35);
  static const lightGreen = Color(0xFFE5EDDE);

  // Reusable information widget.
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

          const SizedBox(height: 5),

          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // Verified harvest allocation section.
  Widget _buildVerifiedHarvest() {
    final order = item.order;

    final actualQuantity = order.actualQuantityKg!;

    final estimatedQuantity = order.expectedQuantityKg;

    final difference = actualQuantity - estimatedQuantity;

    final differencePercentage = estimatedQuantity > 0
        ? (difference / estimatedQuantity) * 100
        : 0.0;

    final differenceColor = difference >= 0
        ? primaryColor
        : Colors.orange.shade900;

    final differenceSign = difference > 0 ? '+' : '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: lightGreen,
        borderRadius: BorderRadius.circular(12),

        border: Border.all(
          color: primaryColor.withOpacity(0.15),
        ),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          // Harvest verification status.
          const Row(
            children: [
              Icon(
                Icons.verified,
                color: primaryColor,
                size: 21,
              ),

              SizedBox(width: 8),

              Expanded(
                child: Text(
                  'Harvest Verified',
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          const Text(
            'Your Actual Harvest Allocation',
            style: TextStyle(
              color: Colors.black54,
              fontSize: 12,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            '${actualQuantity.toStringAsFixed(3)} kg',
            style: const TextStyle(
              color: primaryColor,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),

          const Divider(height: 24),

          // Estimated quantity.
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Estimated quantity',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.black54,
                  ),
                ),
              ),

              Text(
                '${estimatedQuantity.toStringAsFixed(3)} kg',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Quantity variation.
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Quantity difference',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.black54,
                  ),
                ),
              ),

              Flexible(
                child: Text(
                  '$differenceSign'
                  '${difference.toStringAsFixed(3)} kg '
                  '($differenceSign'
                  '${differencePercentage.toStringAsFixed(1)}%)',

                  textAlign: TextAlign.end,

                  style: TextStyle(
                    color: differenceColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Icon(
                order.isCompleted
                    ? Icons.check_circle_outline
                    : Icons.local_shipping_outlined,

                color: primaryColor,
                size: 18,
              ),

              const SizedBox(width: 8),

              Expanded(
                child: Text(
                  order.isCompleted
                      ? 'Order completed'
                      : 'Awaiting delivery',

                  style: const TextStyle(
                    color: primaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Cultivation progress section.
  Widget _buildCultivationProgress() {
    final progress = item.cultivationProgress;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        const Divider(height: 28),

        Row(
          children: [
            const Expanded(
              child: Text(
                'Reported cultivation progress',
                style: TextStyle(
                  fontSize: 12,
                ),
              ),
            ),

            Text(
              progress == null
                  ? 'Unavailable'
                  : '$progress%',

              style: const TextStyle(
                color: primaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),

        if (progress != null) ...[
          const SizedBox(height: 10),

          ClipRRect(
            borderRadius: BorderRadius.circular(10),

            child: LinearProgressIndicator(
              value: (progress / 100)
                  .clamp(0.0, 1.0)
                  .toDouble(),

              minHeight: 7,

              color: primaryColor,

              backgroundColor: const Color(0xFFE5E9E2),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = item.order;

    // Harvest allocation is available only for
    // successfully paid and confirmed/completed orders.
    final bool isHarvestVerified =
        order.actualQuantityKg != null &&
        order.isPaid &&
        (order.isConfirmed || order.isCompleted);

    final statusColor = order.isPaid
        ? primaryColor
        : order.isPendingPayment
            ? Colors.orange.shade800
            : Colors.black54;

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
          // ==========================================
          // 1. CROP HEADER
          // ==========================================

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Container(
                width: 60,
                height: 60,

                decoration: BoxDecoration(
                  color: const Color(0xFFDCEAD5),
                  borderRadius: BorderRadius.circular(12),
                ),

                child: Icon(
                  isHarvestVerified
                      ? Icons.agriculture
                      : Icons.grass,

                  color: primaryColor,
                  size: 32,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      order.displayName,

                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      order.farmName,

                      style: const TextStyle(
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      order.statusLabel,

                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const Divider(height: 28),

          // ==========================================
          // 2. SHARE AND PAYMENT INFORMATION
          // ==========================================

          Row(
            children: [
              _info(
                'Harvest shares',

                '${order.ownershipPercentage
                    .toStringAsFixed(2)}%',
              ),

              const SizedBox(width: 12),

              _info(
                'Order amount',
                order.formattedTotalAmount,
              ),
            ],
          ),

          const SizedBox(height: 18),

          // ==========================================
          // 3. HARVEST INFORMATION
          // ==========================================

          if (isHarvestVerified) ...[
            _buildVerifiedHarvest(),
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                _info(
                  'Estimated quantity',

                  '${order.expectedQuantityKg
                      .toStringAsFixed(3)} kg',
                ),

                const SizedBox(width: 12),

                _info(
                  'Expected harvest',
                  order.expectedHarvestDate.toString(),
                ),
              ],
            ),

            // Display cultivation progress only
            // while a paid order awaits verified harvest.
            if (order.isPaid && order.isConfirmed)
              _buildCultivationProgress(),
          ],

          const SizedBox(height: 18),

          // ==========================================
          // 4. ORDER DETAILS BUTTON
          // ==========================================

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

                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),

              child: Text(
                order.isPendingPayment
                    ? 'View Checkout'
                    : 'View Order Details',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
