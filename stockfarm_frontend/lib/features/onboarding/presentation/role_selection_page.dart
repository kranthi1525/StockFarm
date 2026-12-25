import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../farmer/presentation/farmer_registration_page.dart';
import '../../customer/presentation/customer_registratio_page.dart';

class RoleSelectionPage extends StatelessWidget{
  const RoleSelectionPage({super.key});

  @override
  Widget build(BuildContext context){
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Join StockFarm',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppTheme.darkGreen,
              ),
            ),

            const SizedBox(height: 10),
            const Text(
              'How Would you like to use StockFarm?',
              style: TextStyle(
                fontSize: 16,
                color: AppTheme.textMuted,
              ),
            ),

            InkWell(
              onTap: () {
                // debugPrint('Farmer Selected');
                Navigator.push(
                  context, 
                  MaterialPageRoute(
                    builder: (context) => const FarmerRegistrationPage(),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.agriculture,
                        size: 40,
                        color: AppTheme.darkGreen,
                      ),

                      const SizedBox(width: 16),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Continue as Farmer',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            SizedBox(height: 6),
                            Text(
                              'List crops and manage your harvest shares.',
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
              ),
            ),
            

            const SizedBox(height: 20),
            InkWell(
              onTap: () {
                // debugPrint('customer selected');
                Navigator.push(
                  context, 
                  MaterialPageRoute(
                    builder: (context) => const CustomerRegistrationPage(),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.shopping_basket_outlined,
                        size: 40,
                        color: AppTheme.darkGreen,
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Continue as Customer',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            SizedBox(height: 6),
                            Text(
                              'Explore farms and purchase shares in future harvests.',
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
              ),
            )
            

            
          ],
        ),
      )
    );
  }
}