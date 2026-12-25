import 'package:flutter/material.dart';

import 'features/auth/services/auth_service.dart';

class ApiTestPage extends StatefulWidget{
  const ApiTestPage({super.key});

  @override
  State<ApiTestPage> createState() => _ApiTestPageState();
}

class _ApiTestPageState extends State<ApiTestPage>{

  final AuthService authService = AuthService();

  String message = ' press the button to test API';

  bool isLoading = false;

  Future<void> testLogin() async{
    setState(() {
      isLoading = true;
    });

    try{

      final user = await authService.login(
        email: 'farmer@example.com',
        password: 'TestPassword123',
      );

      if(!mounted) return;

      setState(() {
        message = '''
        Login successful

        Name: ${user.fullName}
        Email: ${user.email}
        Role: ${user.role}
      ''';
      });
    } catch(e){
      if(!mounted) return;

      setState(() {
        message = e.toString();
      });
    }finally{
      if(mounted){
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context){
    return Scaffold(
      appBar: AppBar(
        title: const Text('API Test Page'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                message,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: isLoading ? null : testLogin,
                child: isLoading
                  ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                  : const Text('Test Login API'),
              )
            ]
          )
        )
      )
    );
  }
}