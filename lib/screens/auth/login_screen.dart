import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:wassel_app/providers/auth_provider.dart';
import 'package:wassel_app/providers/restaurant_order_provider.dart';
import 'package:wassel_app/screens/restaurant/orders_list_screen.dart';
import 'package:wassel_app/screens/admin/dashboard_screen.dart';
import 'package:wassel_app/screens/customer/home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  final supabase = Supabase.instance.client;

  Future<void> _login() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('enter_email_password'.tr())),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await supabase.auth.signInWithPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      await authProvider.checkUserRole();
      
      debugPrint('User role after login: ${authProvider.userRole}');
      
      if (mounted) {
        _navigateToRoleScreen(authProvider.userRole);
      }
    } on AuthException catch (e) {
      debugPrint('Auth error: ${e.message}');
      String errorMessage = 'login_error'.tr();
      
      if (e.message.contains('Invalid login credentials')) {
        errorMessage = 'invalid_credentials'.tr();
      } else if (e.message.contains('Email not confirmed')) {
        errorMessage = 'email_not_confirmed'.tr();
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMessage), backgroundColor: Colors.red),
      );
    } catch (e) {
      debugPrint('Unexpected error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('unexpected_error'.tr()), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _navigateToRoleScreen(String? role) {
    if (role == 'admin') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
      );
    } else if (role == 'restaurant') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ChangeNotifierProvider(
            create: (context) => RestaurantOrderProvider(),
            child: const RestaurantOrdersScreen(),
          ),
        ),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const CustomerHomeScreen()),
      );
    }
  }

  void _changeLanguage(Locale locale) {
    context.setLocale(locale);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // زر تغيير اللغة
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    PopupMenuButton<Locale>(
                      icon: const Icon(Icons.language, color: Colors.deepPurple),
                      tooltip: 'language'.tr(),
                      onSelected: _changeLanguage,
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: Locale('ar'),
                          child: Row(
                            children: [
                              Text('🇸🇦'),
                              SizedBox(width: 8),
                              Text('arabic'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: Locale('en'),
                          child: Row(
                            children: [
                              Text('🇬🇧'),
                              SizedBox(width: 8),
                              Text('english'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: Locale('fr'),
                          child: Row(
                            children: [
                              Text('🇫🇷'),
                              SizedBox(width: 8),
                              Text('french'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // ✅ الشعار الجديد (تم التعديل)
                Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage('assets/images/logo.png'),
                      fit: BoxFit.contain,  // تغيير من cover إلى contain لظهور الشعار كاملاً
                    ),
                    borderRadius: BorderRadius.circular(20),  // تغيير إلى زوايا أقل حدة
                  ),
                ),
                const SizedBox(height: 16),
                
                // ✅ أيقونة التوصيل تم إزالتها أو يمكنك إبقاؤها
                // const Icon(Icons.delivery_dining, size: 80, color: Colors.deepPurple),
                // const SizedBox(height: 24),
                
                Text('app_name'.tr(), 
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('app_subtitle'.tr(), 
                  style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 48),
                TextField(
                  controller: _emailController,
                  decoration: InputDecoration(
                    labelText: 'email'.tr(),
                    prefixIcon: const Icon(Icons.email),
                    border: const OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passwordController,
                  decoration: InputDecoration(
                    labelText: 'password'.tr(),
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword ? Icons.visibility_off : Icons.visibility,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                      tooltip: _obscurePassword ? 'show_password'.tr() : 'hide_password'.tr(),
                    ),
                    border: const OutlineInputBorder(),
                  ),
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _login(),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text('login'.tr(), 
                            style: const TextStyle(fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}