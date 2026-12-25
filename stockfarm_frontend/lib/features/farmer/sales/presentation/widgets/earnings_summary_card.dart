import 'package:flutter/material.dart';

import '../../models/farmer_earnings_model.dart';

class EarningsSummaryCard extends StatelessWidget {
  final FarmerEarningsModel earnings;

  const EarningsSummaryCard({
    super.key,
    required this.earnings,
  });

  static const Color primaryColor = Color(0xFF214D35);
  static const Color lightGreen = Color(0xFFE5EDDE);

  Widget _earningRow(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),

      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),

            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),

            child: Icon(icon, color: color, size: 22),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 13),
            ),
          ),

          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, int value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            '$value',
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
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
          const Text(
            'Earnings Overview',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),

          const SizedBox(height: 16),

          // Eligible earnings

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),

            decoration: BoxDecoration(
              color: primaryColor,
              borderRadius: BorderRadius.circular(16),
            ),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                const Text(
                  'Total Eligible Earnings',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  earnings.formattedEligibleEarnings,

                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Completed orders and approved compensation',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          _earningRow(
            'Gross Crop Sales',
            earnings.formattedGrossSales,
            Icons.shopping_bag_outlined,
            primaryColor,
          ),

          const Divider(height: 1),

          _earningRow(
            'Pending Earnings',
            earnings.formattedPendingEarnings,
            Icons.schedule,
            Colors.orange.shade800,
          ),

          const Divider(height: 1),

          _earningRow(
            'Completed Orders',
            earnings.formattedCompletedOrderValue,
            Icons.check_circle_outline,
            primaryColor,
          ),

          const Divider(height: 1),

          _earningRow(
            'Disaster Compensation',
            earnings.formattedDisasterCompensation,
            Icons.health_and_safety_outlined,
            Colors.blue.shade700,
          ),

          const Divider(height: 1),

          _earningRow(
            'Settled Amount',
            earnings.formattedSettledAmount,
            Icons.account_balance_outlined,
            primaryColor,
          ),

          const SizedBox(height: 20),

          // Sales statistics

          Container(
            padding: const EdgeInsets.symmetric(
              vertical: 18,
              horizontal: 6,
            ),

            decoration: BoxDecoration(
              color: lightGreen,
              borderRadius: BorderRadius.circular(12),
            ),

            child: Row(
              children: [
                _stat(
                  'Orders',
                  earnings.confirmedOrders,
                ),

                _stat(
                  'Customers',
                  earnings.totalCustomers,
                ),

                _stat(
                  'Crops',
                  earnings.cropsWithSales,
                ),

                _stat(
                  'Shares Sold',
                  earnings.totalSharesSold,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Settlement information

          if (!earnings.settlementEnabled)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),

              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
              ),

              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Icon(
                    Icons.info_outline,
                    color: Colors.orange.shade800,
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: Text(
                      earnings.isTestMode
                          ? 'Test mode: Earnings are simulated. '
                            'Bank settlements are not enabled.'
                          : 'Bank settlements are currently '
                            'unavailable.',

                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}