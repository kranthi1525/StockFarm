
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/logout_button.dart';
import '../../../core/network/api_client.dart';

import '../../auth/models/user_model.dart';

import 'pages/farmer_home_page.dart';
import 'pages/farmer_profile_page.dart';
import 'pages/crops_page.dart';
import 'pages/farms_page.dart';
import 'pages/orders_page.dart';

class FarmerDashboardPage extends StatefulWidget {
  final UserModel user;

  const FarmerDashboardPage({
    super.key,
    required this.user,
  });

  @override
  State<FarmerDashboardPage> createState() =>
      _FarmerDashboardPageState();
}

class _FarmerDashboardPageState
    extends State<FarmerDashboardPage> {

  int selectedIndex = 0;

  late final List<Widget> pages;

  final ApiClient apiClient = ApiClient();

  final List<String> pageTitles = [
    'StockFarm',
    'My Farm',
    'My Crops',
    'My Orders',
    'My Profile',
  ];

  @override
  void initState() {
    super.initState();

    pages = [
      FarmerHomePage(
        user: widget.user,
        apiClient: apiClient,
      ),

      const FarmsPage(),

      const CropsPage(),

      const OrdersPage(),

      FarmerProfilePage(
        user: widget.user,
        apiClient: apiClient,
      ),
    ];
  }

  void changePage(int index) {
    setState(() {
      selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,

      appBar: AppBar(
        title: Text(
          pageTitles[selectedIndex],
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppTheme.darkGreen,
          ),
        ),

        backgroundColor: AppTheme.background,
        elevation: 0,

        actions: [
          if (selectedIndex != 4) ...[
            LogoutButton(),
            const SizedBox(width: 8),
          ],
        ],
      ),

      body: IndexedStack(
        index: selectedIndex,
        children: pages,
      ),

      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: changePage,

        backgroundColor: Colors.white,

        indicatorColor:
            AppTheme.primaryGreen.withValues(
          alpha: 0.15,
        ),

        height: 72,

        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),

          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Farms',
          ),

          NavigationDestination(
            icon: Icon(Icons.eco_outlined),
            selectedIcon: Icon(Icons.eco),
            label: 'Crops',
          ),

          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Orders',
          ),

          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
