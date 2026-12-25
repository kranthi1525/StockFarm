import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/network/api_exception.dart';

import '../features/auth/models/user_model.dart';
import '../features/auth/services/auth_service.dart';
import '../features/onboarding/presentation/welcome_page.dart';

import 'dashboard_router.dart';

class AuthGuard extends StatefulWidget{

  const AuthGuard({super.key});

  @override
  State<AuthGuard> createState() => _AuthGuardState();
}

class _AuthGuardState extends State<AuthGuard>{

  final AuthService authservice = AuthService();

  bool isLoading = true;

  String? errorMessage;

  UserModel? user;

  @override
  void initState(){
    super.initState();

    checkSession();
  }

  Future<void> checkSession() async{
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try{

      final currentUser = await authservice.getCurrentUser();

      if(!mounted) return;

      if(currentUser != null && !DashboardRouter.supportsRole(currentUser)){
        
        await authservice.logout();
        
        if(!mounted) return;

        setState(() {
          user = null;
        });
      } else {
        
        setState(() {
          user = currentUser;
        });
      }
    } on ApiException catch(e){
      
      if(!mounted) return;

      setState(() {
        errorMessage = e.message;
      });
    } catch(e){

      if(!mounted) return;

      setState(() {
        errorMessage = 'unable to restore your session.';
      });
    } finally {

      if(mounted){
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context){

    if(isLoading){
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.eco_outlined,
                size: 72,
                color: AppTheme.primaryGreen,
              ),

              SizedBox(height: 16,),

              Text(
                'StockFarm',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.darkGreen,
                ),
              ),

              SizedBox(height: 32,),

              CircularProgressIndicator(
                color: AppTheme.primaryGreen,
                strokeWidth: 3,
              ),

              SizedBox(height: 16,),

              Text(
                'Restoring your session...',
                style: TextStyle(
                  color: AppTheme.textMuted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if(errorMessage != null){
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.cloud_off_outlined,
                    size: 64,
                    color: AppTheme.textMuted,
                  ),

                  const SizedBox(height: 20,),

                  const Text(
                    'Unable to connect',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.darkGreen,
                    ),
                  ),

                  const SizedBox(height: 12,),

                  Text(
                    errorMessage!,
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 24,),

                  ElevatedButton(
                    onPressed: checkSession, 
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.darkGreen,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            ),
            
          ),
        ),
      );
    }

    final currentUser = user;

    if(currentUser == null){
      return const WelcomePage();
    }
    return DashboardRouter.getDashboard(currentUser,);
  }
}