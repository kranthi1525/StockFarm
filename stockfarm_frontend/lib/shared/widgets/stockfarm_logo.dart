import 'package:flutter/material.dart';


class StockFarmLogo extends StatelessWidget{
  const StockFarmLogo({super.key});

  @override
  Widget build(BuildContext context){
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.eco,
          size: 70,
          color: Color(0xFFF8F7EF),
        ),
        SizedBox(height: 15),
        Text(
          'StockFarm',
          style: TextStyle(
            fontSize: 50,
            fontWeight: FontWeight.bold,
            color: Color(0xFFF8F7EF),
          ),
        )
      ],

    );
  }
}