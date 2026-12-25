import 'package:flutter/material.dart';

import '../pages/home_page.dart';
import '../pages/marketplace_page.dart';
import '../pages/orders_page.dart';
import '../pages/profile_page.dart';

class CustomerDashboard extends StatefulWidget {
  const CustomerDashboard({super.key});

  @override
  State<CustomerDashboard> createState() =>
      _CustomerDashboardState();
}

class _CustomerDashboardState
    extends State<CustomerDashboard> {

  int _selectedIndex = 0;

  static const Color primaryColor = Color(0xFF214D35);

  static const Color backgroundColor = Color(0xFFF7F7EE);

  void _changePage(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {

    final pages = [
      HomePage(
        onExplore: () => _changePage(1),
      ),
      const MarketplacePage(),
      const OrdersPage(),
      const ProfilePage(),
    ];

    return Scaffold(

      backgroundColor: backgroundColor,

      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: pages,
        ),
      ),

      bottomNavigationBar: NavigationBar(

        selectedIndex: _selectedIndex,

        onDestinationSelected: _changePage,

        backgroundColor: Colors.white,

        indicatorColor: const Color(0xFFDCEAD5),

        elevation: 2,

        destinations: const [

          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(
              Icons.home,
              color: primaryColor,
            ),
            label: 'Home',
          ),

          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(
              Icons.storefront,
              color: primaryColor,
            ),
            label: 'Marketplace',
          ),

          NavigationDestination(
            icon: Icon(Icons.shopping_bag_outlined),
            selectedIcon: Icon(
              Icons.shopping_bag,
              color: primaryColor,
            ),
            label: 'Orders',
          ),

          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(
              Icons.person,
              color: primaryColor,
            ),
            label: 'Profile',
          ),

        ],
      ),
    );
  }
}