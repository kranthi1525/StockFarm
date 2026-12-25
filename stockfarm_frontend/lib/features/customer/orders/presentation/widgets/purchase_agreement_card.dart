import 'package:flutter/material.dart';

import '../../models/purchase_agreement_model.dart';

class PurchaseAgreementCard extends StatelessWidget {

  final PurchaseAgreementModel agreement;

  final bool accepted;
  final bool enabled;

  final ValueChanged<bool> onChanged;

  const PurchaseAgreementCard({
    super.key,
    required this.agreement,
    required this.accepted,
    this.enabled = true,
    required this.onChanged,    
  });

  static const Color primaryColor = Color(0xFF214D35);

  @override
  Widget build(BuildContext context){

    return Container(
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.grey.shade200,
        ),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              const Icon(
                Icons.description_outlined,
                color: primaryColor,
                size: 28,
              ),

              const SizedBox(width: 12,),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      agreement.title,

                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),

                    Text(
                      'Verison ${agreement.version}',
                       style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    )
                  ],
                ),
              )
            ],
          ),

          const SizedBox(height: 12,),

          const Divider(),

          const SizedBox(height: 8,),

          ...agreement.conditions.map(
            (condition) => Padding(
              padding:  const EdgeInsets.only(bottom: 16),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(
                    condition.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 5,),

                  Text(
                    condition.description,

                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),

          Container(
            padding: const EdgeInsets.all(12),

            decoration: BoxDecoration(
              color: const Color(0xFFFFF4DF),
              borderRadius: BorderRadius.circular(10),
            ),

            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                const Icon(
                  Icons.info_outline,
                  color: Colors.brown,
                  size: 20,
                ),

                const SizedBox(width: 8,),

                Expanded(
                  child: Text(
                     'Maximum compensation under the '
                    'current test policy: '
                    '${agreement.maximumDisasterCompensationPercentage}% '
                    'of collected crop payments, subject '
                    'to verified eligible losses.',

                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: Colors.brown,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12,),

          CheckboxListTile(
            contentPadding: EdgeInsets.zero,

            activeColor: primaryColor,
            controlAffinity: ListTileControlAffinity.leading,
            value: accepted,

            onChanged: enabled
                ? (value) => onChanged(value ?? false)
                : null,

            title: const Text(
              'I have read and accept all purchase '
              'conditions and agricultural risks.',

              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}