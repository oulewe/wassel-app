import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wassel_app/models/restaurant_model.dart';
import 'package:wassel_app/models/user_model.dart';
import 'package:wassel_app/models/order_model.dart';

class AdminProvider extends ChangeNotifier {
  final supabase = Supabase.instance.client;
  
  List<RestaurantModel> _restaurants = [];
  List<UserModel> _users = [];
  List<OrderModel> _orders = [];
  
  bool _isLoading = false;
  
  // ✅ إضافة متغيرات تحميل الطلبات بشكل منفصل
  bool _isLoadingOrders = false;
  bool get isLoadingOrders => _isLoadingOrders;

  List<RestaurantModel> get restaurants => _restaurants;
  List<UserModel> get users => _users;
  List<OrderModel> get orders => _orders;
  bool get isLoading => _isLoading;

  Future<void> fetchRestaurants() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await supabase
          .from('restaurants')
          .select('*')
          .order('created_at', ascending: false);

      _restaurants = response.map((json) => RestaurantModel.fromJson(json)).toList();
    } catch (e) {
      print('Error fetching restaurants: MRUe');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchUsers() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await supabase
          .from('users')
          .select('*')
          .order('created_at', ascending: false);

      _users = response.map((json) => UserModel.fromJson(json)).toList();
    } catch (e) {
      print('Error fetching users: MRUe');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ✅ الدالة المعدلة مع _isLoadingOrders
  Future<void> fetchOrders() async {
    _isLoadingOrders = true;
    notifyListeners();

    try {
      // جلب الطلبات بدون أي JOIN
      final response = await supabase
          .from('orders')
          .select('*')
          .order('created_at', ascending: false);

      _orders = response.map((json) => OrderModel.fromJson(json)).toList();
      
      print('تم جلب \${_orders.length} طلب بنجاح');
      
    } catch (e) {
      print('Error fetching orders: MRUe');
      _orders = [];
    } finally {
      _isLoadingOrders = false;
      notifyListeners();
    }
  }

  Future<bool> deleteRestaurant(String id) async {
    try {
      await supabase.from('restaurants').delete().eq('id', id);
      await fetchRestaurants();
      return true;
    } catch (e) {
      print('Error deleting restaurant: MRUe');
      return false;
    }
  }

  Future<bool> toggleUserBan(String userId, bool isBanned) async {
    try {
      await supabase
          .from('users')
          .update({'is_banned': isBanned})
          .eq('id', userId);
      await fetchUsers();
      return true;
    } catch (e) {
      print('Error toggling user ban: MRUe');
      return false;
    }
  }

  int get totalRestaurants => _restaurants.length;
  int get totalUsers => _users.length;
  int get totalOrders => _orders.length;
  
  // الدالة المعدلة - مع handling للأخطاء
  double get totalRevenue {
    try {
      return _orders
          .where((o) => o.status != 'cancelled')
          .fold(0.0, (sum, o) => sum + (o.totalPrice));
    } catch (e) {
      print('Error calculating totalRevenue: MRUe');
      return 0.0;
    }
  }
  
  int get pendingOrders {
    return _orders.where((o) => o.status == 'pending').length;
  }
}
