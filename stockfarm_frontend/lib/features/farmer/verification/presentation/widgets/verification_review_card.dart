import 'package:flutter/material.dart';

class VerificationReviewCard extends StatelessWidget {

  final String title;
  final IconData icon;
  final Map<String, String> detials;

  const VerificationReviewCard({

    super.key,

    required this.title,
    required this.icon,
    required this.detials,
  });

  static const Color green = Color(0xFF214D35);

  @override
  Widget build(BuildContext context){

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.green.shade200,
        ),
      ),

      child: Column(
        crossAxisAlignment:  CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Icon(icon, color: green, size: 22,),
              const SizedBox(width: 10,),

              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    color: green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8,),

          const Divider(),

          ...detials.entries.map(
            (entry) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),

              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Expanded(
                    flex: 4,
                    child: Text(
                      entry.key,
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 13,
                      ),
                    ),
                  ),

                  const SizedBox(width: 12,),

                  Expanded(
                    flex: 5,
                    child: Text(
                      entry.value,
                      textAlign: TextAlign.end,

                      style:const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}