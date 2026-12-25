import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/network/api_exception.dart';

import '../services/auth_service.dart';

import '../../farmer/presentation/farmer_dashboard_page.dart';
import '../../customer/presentation/customer_dashboard_page.dart';

import '../../onboarding/presentation/role_selection_page.dart';

import '../../../app/dashboard_router.dart';

class LoginPage extends StatefulWidget{
  const LoginPage({super.key});
  
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>{

  final _formKey = GlobalKey<FormState>();

  final emailController = TextEditingController();
  
  final passwordController = TextEditingController();

  final AuthService authservice = AuthService();

  bool isPasswordVisible = false;

  bool isLoading = false;

  @override
  void dispose(){
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> login() async{
    
    if(isLoading) return;

    if(_formKey.currentState?.validate() != true){
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      isLoading = true;
    });

    try{

      final user = await authservice.login(
        email: emailController.text.trim(), 
        password: passwordController.text,
      );

      if(!mounted) return;
      // Keyword	Meaning
      // late	Initialize the variable later
      // final	Assign its value only once
      // Widget	The variable can hold a Flutter widget

      if (!DashboardRouter.supportsRole(user)) {

        await authservice.logout();

        throw const ApiException(
          'This account cannot access the mobile app.',
        );
      }

      final dashboard = DashboardRouter.getDashboard(user);

      Navigator.pushAndRemoveUntil(
        context, 
        MaterialPageRoute(
          builder: (context) => dashboard,
        ), 
        (route) => false,
      );
    } on ApiException catch(e){
      
      if(!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } catch (e){

      if(!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Something went wrong. Please try again.'),
          
        ),
      );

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

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        elevation: 0,
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),

          child: Form(
            key: _formKey,

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                const SizedBox(height: 24,),

                const Center(
                  child: Icon(
                    Icons.eco_outlined,
                    size:64,
                    color:AppTheme.primaryGreen,
                  ),
                ),

                const SizedBox(height: 12,),

                const Center(
                  child: Text(
                    'StockFarm',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.darkGreen,
                    ),
                  ),
                ),

                const SizedBox(height: 8,),

                const Center(
                  child: Text(
                    'Grow Together, Harvest Together.',
                    style: TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 14,
                    ),
                  ),
                ),

                const SizedBox(height: 48,),

                const Text(
                  'Welcome back!',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.darkGreen,
                  ),
                ),

                const SizedBox(height: 8,),

                const Text(
                  'Sign in to continue to your account.',
                  style: TextStyle(
                    fontSize: 15,
                    color: AppTheme.textMuted,
                  ),
                ),

                const SizedBox(height: 32,),

                const Text(
                  'Email Address',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 8,),

                TextFormField(
                  controller: emailController,
                  enabled: !isLoading,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,

                  decoration: const InputDecoration(
                    hintText: 'Enter you email address',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.email_outlined),
                  ),

                  validator: (value){
                    final email = value?.trim() ?? '';

                    if(email.isEmpty){
                      return 'Please enter your email address';
                    }

                    if (!RegExp(
                      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                    ).hasMatch(email)) {
                      return 'Enter a valid email address';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 20),

                const Text(
                  'Password',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 8),

                TextFormField(
                  controller: passwordController,
                  enabled: !isLoading,
                  obscureText: !isPasswordVisible,
                  textInputAction: TextInputAction.done,

                  onFieldSubmitted: (_) => login(),

                  decoration: InputDecoration(
                    hintText: 'Enter your password',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.lock_outline),

                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() {
                          isPasswordVisible = !isPasswordVisible;
                        });
                      },

                      icon: Icon(
                        isPasswordVisible
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                    ),
                  ),

                  validator: (value) {

                    if (value == null || value.isEmpty) {
                      return 'Please enter your password';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 28),

                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : login, 
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.darkGreen,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                          AppTheme.darkGreen.withValues(alpha: 0.7),
                      elevation: 0,

                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: isLoading

                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )

                        : const Text(
                            'Sign In',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
               const SizedBox(height: 20),

                Center(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,

                    children: [

                      const Text(
                        "Don't have an account?",
                      ),

                      TextButton(
                        onPressed: isLoading ? null : () {

                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const RoleSelectionPage(),
                            ),
                          );

                        },

                        child: const Text(
                          'Create Account',
                          style: TextStyle(
                            color: AppTheme.primaryGreen,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}