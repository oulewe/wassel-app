import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/takeaway_order_model.dart';

class TakeawayProvider extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  
  List<TakeawayOrderModel> _orders = [];
  bool _isLoading = false;
  String? _error;
  String? _restaurantName; // ✅ أضف هذا

  List<TakeawayOrderModel> get orders => _orders;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get restaurantName => _restaurantName; // ✅ أضف هذا

  // جلب طلبات الاستلام لمطعم معين
  Future<void> fetchTakeawayOrders(String restaurantId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // ✅ جلب اسم المطعم أيضاً
      final restaurantResponse = await _supabase
          .from('restaurants')
          .select('name')
          .eq('id', restaurantId)
          .maybeSingle();
      
      if (restaurantResponse != null) {
        _restaurantName = restaurantResponse['name']?.toString();
      }
      
      final response = await _supabase
          .from('takeaway_orders')
          .select()
          .eq('restaurant_id', restaurantId)
          .order('created_at', ascending: false);

      _orders = response.map((json) => TakeawayOrderModel.fromJson(json)).toList();
    } catch (e) {
      _error = e.toString();
      debugPrint('Error fetching takeaway orders: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ✅ إضافة طلب استلام جديد (معدل - لا نرسل id)
  Future<bool> addTakeawayOrder(TakeawayOrderModel order) async {
    try {
      // ✅ لا نرسل id، دع Supabase يولدها تلقائياً
      final Map<String, dynamic> data = {
        'restaurant_id': order.restaurantId,
        'customer_name': order.customerName,
        'customer_phone': order.customerPhone,
        'items': order.items.map((e) => e.toJson()).toList(),
        'total_price': order.totalPrice,
        'payment_method': order.paymentMethod,
        'created_at': order.createdAt.toIso8601String(),
        'is_paid': order.isPaid,
        'notes': order.notes,
      };
      
      final response = await _supabase
          .from('takeaway_orders')
          .insert(data)
          .select();

      if (response.isNotEmpty) {
        final newOrder = TakeawayOrderModel.fromJson(response.first);
        _orders.insert(0, newOrder);
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error adding takeaway order: $e');
      return false;
    }
  }

  // طباعة تقرير الطلبات
  Future<String> generateReport(DateTime startDate, DateTime endDate) async {
    final filteredOrders = _orders.where((order) =>
        order.createdAt.isAfter(startDate) &&
        order.createdAt.isBefore(endDate)).toList();

    double totalRevenue = filteredOrders.fold(0, (sum, order) => sum + order.totalPrice);
    int totalOrders = filteredOrders.length;

    return '''
    =================================
    تقرير طلبات الاستلام المباشر
    =================================
    الفترة: ${startDate.toLocal().toString().split(' ')[0]} - ${endDate.toLocal().toString().split(' ')[0]}
    ---------------------------------
    عدد الطلبات: $totalOrders
    إجمالي الإيرادات: ${totalRevenue.toStringAsFixed(2)} MRU
    =================================
    ''';
  }
  
  // ✅ دالة لتحديث اسم المطعم يدوياً
  void setRestaurantName(String name) {
    _restaurantName = name;
    notifyListeners();
  }
}