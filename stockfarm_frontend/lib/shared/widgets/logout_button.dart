import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import 'package:stockfarm/core/network/api_exception.dart';

import '../../features/auth/services/auth_service.dart';
import '../../features/auth/presentation/login_page.dart';

class LogoutButton extends StatefulWidget{

  const LogoutButton({super.key});

  @override
  State<LogoutButton> createState() => _LogoutButtonState();
}

class _LogoutButtonState extends State<LogoutButton> {

  final AuthService authservice = AuthService();

  bool isLoading = false;

  Future<void> logout() async{

    if(isLoading) return;

    setState(() {
      isLoading = true;
    });

    try{

      final confirmed = await showDialog(
        context: context, 
        builder: (dialogContext){
          return AlertDialog(
            title: const Text('Logout'),

            content: const Text('Are you sure you want to logout?',),
            actions: [
              TextButton(
                onPressed: (){
                  Navigator.pop(dialogContext, false,);
                }, 
                child: const Text('Cancel'),
              ),

              TextButton(
                onPressed: (){
                  Navigator.pop(dialogContext, true);
                },
                child: const Text(
                  'Logout',
                  style: TextStyle(
                    color: Colors.red,
                  ),
                ),
              ),
            ],
          );
        },
      );

      if (confirmed != true || !mounted) return;

      await authservice.logout();

      if(!mounted) return;

      Navigator.pushAndRemoveUntil(
        context, 
        MaterialPageRoute(
          builder: (context) => const LoginPage(),
          ), 
        (route)=>false,
      );
    } on ApiException catch(e){
      if(!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to logout. Please try again.'),
        ),
      );
    }finally {
      if(mounted){
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {

    return IconButton(
      tooltip: 'Logout',

      onPressed: isLoading ? null : logout,

      icon: isLoading

          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
              ),
            )

          : const Icon(
              Icons.logout_outlined,
              color: AppTheme.darkGreen,
            ),
    );
  }
}