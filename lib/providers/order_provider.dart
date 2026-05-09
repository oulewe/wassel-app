import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wassel_app/models/order_model.dart';
import 'package:wassel_app/models/cart_item.dart';

class OrderProvider extends ChangeNotifier {
  final supabase = Supabase.instance.client;
  List<OrderModel> _orders = [];
  bool _isLoading = false;
  bool _isPlacingOrder = false;

  List<OrderModel> get orders => _orders;
  bool get isLoading => _isLoading;
  bool get isPlacingOrder => _isPlacingOrder;

  Future<void> fetchOrders() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      final response = await supabase
          .from('orders')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      _orders = response.map((json) => OrderModel.fromJson(json)).toList();
      print('✅ تم جلب ${_orders.length} طلب للعميل');
    } catch (e) {
      print('❌ Error fetching orders: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> cancelOrder(String orderId) async {
    try {
      await supabase
          .from('orders')
          .update({'status': 'cancelled'})
          .eq('id', orderId);

      final index = _orders.indexWhere((o) => o.id == orderId);
      if (index != -1) {
        _orders[index].status = 'cancelled';
        notifyListeners();
      }
      print('✅ تم إلغاء الطلب: $orderId');
    } catch (e) {
      print('❌ Error cancelling order: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> placeOrder({
    required List<CartItem> items,
    required double totalPrice,
    required String restaurantId,
    required String address,
    required String phoneNumber,
    String? notes,
    DateTime? scheduledTime,
  }) async {
    _isPlacingOrder = true;
    notifyListeners();

    try {
      final user = supabase.auth.currentUser;
      if (user == null) {
        throw Exception('الرجاء تسجيل الدخول أولاً');
      }

      if (items.isEmpty) {
        throw Exception('السلة فارغة');
      }

      if (address.isEmpty) {
        throw Exception('الرجاء إدخال عنوان التوصيل');
      }

      if (phoneNumber.isEmpty) {
        throw Exception('الرجاء إدخال رقم الهاتف');
      }

      if (restaurantId.isEmpty) {
        throw Exception('معرف المطعم مطلوب');
      }

      print('========== 🔍 بدء إنشاء الطلب ==========');
      print('📦 بيانات الطلب:');
      print('  - user_id: ${user.id}');
      print('  - restaurant_id المستهدف: $restaurantId');
      print('  - total_price: $totalPrice');
      print('  - عدد العناصر: ${items.length}');
      if (scheduledTime != null) {
        print('  - وقت الجدولة: ${scheduledTime.toIso8601String()}');
      }

      // ✅ استخدام الخصائص الجديدة لـ CartItem
      final orderItems = items.map((item) => {
        'id': item.menuItemId ?? item.id,
        'name': item.name,
        'price': item.price,
        'quantity': item.quantity,
        'total': item.totalPrice,
      }).toList();

      final orderData = {
        'user_id': user.id,
        'restaurant_id': restaurantId,
        'items': orderItems,
        'total_price': totalPrice,
        'status': 'pending',
        'address': address,
        'phone_number': phoneNumber,
        'notes': notes ?? '',
        'payment_method': 'cash',
        'delivery_fee': 2.00,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
        if (scheduledTime != null) 'scheduled_time': scheduledTime!.toIso8601String(),
      };

      final response = await supabase
          .from('orders')
          .insert(orderData)
          .select()
          .single();

      print('========== 🔍 التحقق من الطلب ==========');
      print('🔍 الطلب تم إنشاؤه مع restaurant_id: ${response['restaurant_id']}');
      print('🔍 المطعم المستهدف: $restaurantId');
      print('🔍 هل هما متطابقان؟ ${response['restaurant_id'] == restaurantId}');
      print('🔍 Order ID: ${response['id']}');
      print('🔍 Status: ${response['status']}');
      if (scheduledTime != null) {
        print('🔍 وقت الجدولة: ${response['scheduled_time']}');
      }
      print('=========================================');

      final newOrder = OrderModel.fromJson(response);
      _orders.insert(0, newOrder);
      
      notifyListeners();
      
      return response;
    } catch (e) {
      print('❌ Error placing order: $e');
      throw Exception('فشل في إنشاء الطلب: ${e.toString()}');
    } finally {
      _isPlacingOrder = false;
      notifyListeners();
    }
  }

  Future<List<OrderModel>> fetchRestaurantOrders(String restaurantId) async {
    print('========== 🔍 جلب طلبات المطعم ==========');
    print('🏪 Restaurant ID: $restaurantId');
    
    try {
      final response = await supabase
          .from('orders')
          .select('*')
          .eq('restaurant_id', restaurantId)
          .order('created_at', ascending: false);

      print('✅ تم جلب ${response.length} طلب للمطعم');
      
      for (var order in response) {
        print('  - Order ID: ${order['id']}, Status: ${order['status']}');
      }
      
      print('=========================================');
      
      return response.map((json) => OrderModel.fromJson(json)).toList();
    } catch (e) {
      print('❌ Error fetching restaurant orders: $e');
      return [];
    }
  }

  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    try {
      await supabase
          .from('orders')
          .update({
            'status': newStatus,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', orderId);

      final index = _orders.indexWhere((o) => o.id == orderId);
      if (index != -1) {
        _orders[index].status = newStatus;
        notifyListeners();
      }
      print('✅ تم تحديث حالة الطلب $orderId إلى $newStatus');
    } catch (e) {
      print('❌ Error updating order status: $e');
      rethrow;
    }
  }

  Future<OrderModel?> fetchOrderById(String orderId) async {
    try {
      final response = await supabase
          .from('orders')
          .select()
          .eq('id', orderId)
          .single();

      return OrderModel.fromJson(response);
    } catch (e) {
      print('❌ Error fetching order by id: $e');
      return null;
    }
  }

  Future<List<OrderModel>> fetchTodayRestaurantOrders(String restaurantId) async {
    try {
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final endOfDay = DateTime(today.year, today.month, today.day, 23, 59, 59);

      final response = await supabase
          .from('orders')
          .select()
          .eq('restaurant_id', restaurantId)
          .gte('created_at', startOfDay.toIso8601String())
          .lte('created_at', endOfDay.toIso8601String())
          .order('created_at', ascending: false);

      return response.map((json) => OrderModel.fromJson(json)).toList();
    } catch (e) {
      print('❌ Error fetching today restaurant orders: $e');
      return [];
    }
  }

  Future<double> getRestaurantTotalSales(String restaurantId) async {
    try {
      final response = await supabase
          .from('orders')
          .select('total_price')
          .eq('restaurant_id', restaurantId)
          .eq('status', 'delivered');

      double total = 0;
      for (var order in response) {
        total += (order['total_price'] as num).toDouble();
      }
      print('💰 إجمالي مبيعات المطعم: ${total.toStringAsFixed(2)} MRU');
      return total;
    } catch (e) {
      print('❌ Error calculating total sales: $e');
      return 0;
    }
  }
}