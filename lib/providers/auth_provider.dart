import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'package:wassel_app/providers/restaurant_order_provider.dart';
import 'package:wassel_app/screens/restaurant/orders_list_screen.dart';
import 'package:wassel_app/screens/admin/dashboard_screen.dart';
import 'package:wassel_app/screens/customer/home_screen.dart';

class AuthProvider extends ChangeNotifier {
  final supabase = Supabase.instance.client;
  String? _userRole;
  bool _isLoading = false;

  String? get userRole => _userRole;
  bool get isLoading => _isLoading;

  Future<void> checkUserRole() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      final response = await supabase
          .from('users')
          .select('role')
          .eq('id', user.id)
          .maybeSingle();

      if (response != null) {
        _userRole = response['role'] ?? 'customer';
      } else {
        await supabase.from('users').insert({
          'id': user.id,
          'email': user.email,
          'name': user.email?.split('@').first ?? 'مستخدم',
          'role': 'customer',
        });
        _userRole = 'customer';
      }
      
      print('User role: $_userRole');
    } catch (e) {
      print('Error checking user role: $e');
      _userRole = 'customer';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await supabase.auth.signOut();
    _userRole = null;
    notifyListeners();
  }

  String getInitialRoute() {
    print('Redirecting to: $_userRole');
    if (_userRole == 'admin') return '/admin';
    if (_userRole == 'restaurant') return '/restaurant';
    return '/customer';
  }
  
  // دالة مساعدة للتوجيه مع Provider
  Widget getInitialScreen(BuildContext context) {
    print('Redirecting to: $_userRole');
    
    if (_userRole == 'admin') {
      return const AdminDashboardScreen();
    }
    
    if (_userRole == 'restaurant') {
      return ChangeNotifierProvider(
        create: (_) => RestaurantOrderProvider(),
        child: const RestaurantOrdersScreen(),
      );
    }
    
    return const CustomerHomeScreen();
  }
}