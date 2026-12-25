import 'package:flutter/material.dart';

import '../../models/order_model.dart';

class PaymentSuccessPage extends StatelessWidget {
  final OrderModel order;

  const PaymentSuccessPage({
    super.key,
    required this.order,
  });

  static const Color primaryColor =
      Color(0xFF214D35);

  static const Color backgroundColor =
      Color(0xFFF7F7EE);

  Widget _information(
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 9,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        title: const Text('Purchase Confirmed'),
        backgroundColor: backgroundColor,
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),

          child: Column(
            children: [
              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(22),
                decoration: const BoxDecoration(
                  color: Color(0xFFDCEAD5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle,
                  size: 65,
                  color: primaryColor,
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'Payment Successful!',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),

              const SizedBox(height: 10),

              const Text(
                'Your harvest shares have been '
                'successfully purchased.',
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 20),

              Text(
                order.formattedTotalAmount,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),

              const Text(
                'Test payment confirmed',
                style: TextStyle(
                  color: Colors.black54,
                ),
              ),

              const SizedBox(height: 25),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      BorderRadius.circular(18),
                ),

                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.displayName,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(order.farmName),

                    const Divider(height: 28),

                    _information(
                      'Order number',
                      order.orderNumber,
                    ),

                    _information(
                      'Purchased shares',
                      '${order.shares} / '
                      '${order.totalSharesSnapshot}',
                    ),

                    _information(
                      'Harvest allocation',
                      '${order.ownershipPercentage
                      .toStringAsFixed(2)}%',
                    ),

                    _information(
                      'Estimated quantity',
                      '${order.expectedQuantityKg
                      .toStringAsFixed(2)} kg',
                    ),

                    _information(
                      'Expected harvest',
                      order.expectedHarvestDate
                          .toString(),
                    ),

                    _information(
                      'Payment status',
                      'Paid',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCEAD5),
                  borderRadius:
                      BorderRadius.circular(12),
                ),
                child: const Row(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: primaryColor,
                    ),

                    SizedBox(width: 10),

                    Expanded(
                      child: Text(
                        'Your final harvest quantity '
                        'depends on the actual '
                        'verified crop yield.',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),

      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: primaryColor,
              minimumSize: const Size(
                double.infinity,
                54,
              ),
            ),
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text('Done'),
          ),
        ),
      ),
    );
  }
}