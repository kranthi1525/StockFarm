import 'package:flutter/material.dart';

class VerificationProgress extends StatelessWidget{

  final int currentStep;
  final int totalStep;

  const VerificationProgress({
    super.key,
    required this.currentStep,
    required this.totalStep,
  });

  @override
  Widget build(BuildContext context){

    final progress = (currentStep +1 )/ totalStep;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(
          'STEO ${currentStep + 1} OF $totalStep',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Color(0xFF214D35),
          ),
        ),

        const SizedBox(height: 10,),

        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 7,
            backgroundColor: const Color(0xFFDEE7DA),
            color: const Color(0xFF214D35),
          ),
        ),
      ],
    );
  }
}