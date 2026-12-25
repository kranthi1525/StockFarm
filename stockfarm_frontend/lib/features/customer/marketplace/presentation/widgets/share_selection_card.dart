import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../models/marketplace_details_model.dart';
import '../../models/purchase_summary_model.dart';


class ShareSelectionCard extends StatelessWidget {

  final MarketplaceDetailsModel details;

  final int selectedShares;

  final ValueChanged<int> onChanged;

  const ShareSelectionCard({

    super.key,
    required this.details,
    required this.selectedShares,
    required this.onChanged,
  });

  static const Color primaryColor = Color(0xFF214D35);

  static const Color lightGreen = Color(0xFFE0EAD8);

  int get minimumShares => math.max(1, details.minimumShares);

  int get maximumShares => math.min(details.maximumShares, details.listing.availableShares);

  bool get canSelect => details.listing.canPurchase && maximumShares >= minimumShares;

  void _changeShares(int value){
    if(!canSelect) return;

    final validValue = value.clamp(minimumShares, maximumShares).toInt();

    onChanged(validValue);
  }

  Widget _summaryRow(
    String label,
    String value,
  ){

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),

      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: Colors.black54,
                fontSize: 13,
              ),
            ),
          ),

          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _quantityButton({
    required IconData icon,
    required VoidCallback? onPressed,
  }) {

    return IconButton(
      onPressed: onPressed,

      style: IconButton.styleFrom(
        backgroundColor: lightGreen,
        foregroundColor: primaryColor,
        minimumSize: const Size(48, 48),
      ),

      icon: Icon(icon),
    );
  }

  Widget _buildUnavailable(){
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),

      child: const Column(
        children: [
          Icon(
            Icons.event_busy_outlined,
            color: Colors.orange,
            size: 36,
          ),

          SizedBox(height: 12,),
          
          Text(
            'shares currently unavailable',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),

          SizedBox(height: 6,),

          Text(
            'This listing is no longer accepting purchases.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context){

    if(!canSelect){
      return _buildUnavailable();
    }

    final quantity = selectedShares.clamp(minimumShares, maximumShares).toInt();

    final Summary = PurchaseSummaryModel(details: details, selectedShares: selectedShares);

    final quickOptions = [1, 5, 10, 25, 50]
            .where(
              (value) => value >= minimumShares && value <= maximumShares,
            ).toList();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadiusGeometry.circular(16),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            'Select Your Shares',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),

          const SizedBox(height: 6,),

          Text(
            '$maximumShares shares available for purchase',
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 24,),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,

            children: [
              _quantityButton(
                icon: Icons.remove, 
                onPressed: quantity > minimumShares ? () => _changeShares(quantity - 1) : null,
              ),

              SizedBox(
                width: 100,

                child: Column(
                  children: [
                    Text(
                      '$quantity',
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),

                    const Text('Shares'),
                  ],
                ),
              ),

              _quantityButton(
                icon: Icons.add, 
                onPressed: quantity < maximumShares ? () => _changeShares(quantity + 1) : null,
              ),

            ],
          ),

          const SizedBox(height: 12,),

          if(maximumShares > minimumShares)
            Slider(
              value: quantity.toDouble(),

              min: minimumShares.toDouble(),

              max: maximumShares.toDouble(),

              divisions:
                  maximumShares - minimumShares,

              activeColor: primaryColor,

              inactiveColor: lightGreen,

              label: '$quantity shares',

              onChanged: (value) {
                _changeShares(value.round());
              },
            ),

          Center(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,

             children: [
                for (final option in quickOptions)
                  ChoiceChip(
                    label: Text('$option shares'),

                    selected: quantity == option,

                    selectedColor: lightGreen,

                    onSelected: (_) {
                      _changeShares(option);
                    },
                  ),
              ],
            ),
          ),

          const Divider(height: 32),

          _summaryRow(
            'Price per share',
            details.listing.formattedPrice,
          ),

          _summaryRow(
            'Harvest allocation',
            '${Summary.ownershipPercentage.toStringAsFixed(1)}%',
          ),

          _summaryRow(
            'Estimated produce',
            '${Summary.expectedQuantity.toStringAsFixed(2)} kg',
          ),

          const Divider(height: 28),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Purchase Subtotal',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              Text(
                Summary.formattedSubtotal,

                style: const TextStyle(
                  color: primaryColor,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Container(
            padding: const EdgeInsets.all(12),

            decoration: BoxDecoration(
              color: lightGreen,
              borderRadius: BorderRadius.circular(10),
            ),

            child: const Row(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Icon(
                  Icons.info_outline,
                  size: 20,
                  color: primaryColor,
                ),

                SizedBox(width: 10),

                Expanded(
                  child: Text(
                    'The actual quantity you receive '
                    'depends on the final verified '
                    'crop harvest. Estimated produce '
                    'is not guaranteed.',

                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                    ),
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