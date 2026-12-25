import 'package:flutter/material.dart';

import '../features/customer/presentation/customer_dashboard_page.dart';
import '../features/farmer/presentation/farmer_dashboard_page.dart';
import '../features/auth/models/user_model.dart';


class DashboardRouter {

  static bool supportsRole(UserModel user){
    return user.isFarmer || user.isCustomer;
  }

  static Widget getDashboard(UserModel user){
    
    if(user.isFarmer){
      return FarmerDashboardPage(user: user);
    }

    if(user.isCustomer){
      return CustomerDashboard();
    }

    throw UnsupportedError(
      'Unsupported user role: ${user.role}',
    );
  }
}