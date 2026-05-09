import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wassel_app/models/restaurant_order_model.dart';
import 'package:wassel_app/services/notification_service.dart';

class RestaurantOrderProvider extends ChangeNotifier {
  final supabase = Supabase.instance.client;
  List<RestaurantOrderModel> _orders = [];
  bool _isLoading = false;
  String? _restaurantId;
  
  RealtimeChannel? _ordersChannel;

  List<RestaurantOrderModel> get orders => _orders;
  bool get isLoading => _isLoading;
  String? get restaurantId => _restaurantId;

  Future<void> init(String restaurantId) async {
    _restaurantId = restaurantId;
    await fetchOrders();
    subscribeToNewOrders();
  }

  Future<void> fetchOrders() async {
    if (_restaurantId == null) {
      print('❌ Restaurant ID is null, cannot fetch orders');
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      print('========== 🔍 جلب طلبات المطعم ==========');
      print('🏪 Restaurant ID: $_restaurantId');
      
      final response = await supabase
          .from('orders')
          .select('*, restaurants(name)')
          .eq('restaurant_id', _restaurantId!)
          .order('created_at', ascending: false);

      _orders = [];
      
      for (var json in response) {
        final order = RestaurantOrderModel.fromJson(json);
        _orders.add(order);
      }
      
      print('✅ تم جلب ${_orders.length} طلب للمطعم');
      
      for (var order in _orders) {
        print('  - طلب: ${order.id}, الحالة: ${order.status}');
      }
      print('=========================================');
      
    } catch (e) {
      print('❌ Error fetching orders: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchRestaurantOrders(String restaurantId) async {
    print('========== 🔍 جلب طلبات للمطعم ==========');
    print('🏪 Restaurant ID: $restaurantId');
    
    if (restaurantId.isEmpty) {
      print('❌ Restaurant ID is empty, cannot fetch orders');
      return;
    }

    _restaurantId = restaurantId;
    _isLoading = true;
    notifyListeners();

    try {
      final response = await supabase
          .from('orders')
          .select('*')
          .eq('restaurant_id', restaurantId)
          .order('created_at', ascending: false);
      
      print('🔍 عدد الطلبات الموجودة: ${response.length}');
      
      for (var order in response) {
        print('  - طلب: ${order['id']}, الحالة: ${order['status']}');
      }
      
      _orders = response.map((json) => RestaurantOrderModel.fromJson(json)).toList();
      
      print('✅ تم تحويل ${_orders.length} طلب إلى نموذج');
      print('=========================================');
      
    } catch (e) {
      print('❌ Error fetching restaurant orders: $e');
      _orders = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    try {
      print('🔄 تحديث حالة الطلب $orderId إلى $newStatus');
      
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
        print('✅ تم تحديث حالة الطلب بنجاح');
      }
    } catch (e) {
      print('❌ Error updating order: $e');
      rethrow;
    }
  }

  Future<void> updateOrderStatusAndRefresh(String orderId, String newStatus) async {
    await updateOrderStatus(orderId, newStatus);
    await fetchOrders();
  }

  void subscribeToNewOrders() {
    if (_restaurantId == null) return;
    
    print('🔔 بدء الاستماع للطلبات الجديدة للمطعم: $_restaurantId');
    
    _ordersChannel = supabase
        .channel('orders_channel_$_restaurantId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'orders',
          callback: (payload) {
            final newOrder = payload.newRecord;
            
            if (newOrder['restaurant_id'] == _restaurantId) {
              print('🔔 طلب جديد! ID: ${newOrder['id']}');
              
              NotificationService().showNotification(
                title: 'طلب جديد!',
                body: 'لديك طلب جديد بقيمة ${newOrder['total_price']} MRU',
                id: DateTime.now().millisecondsSinceEpoch,
              );
              
              fetchOrders();
            }
          },
        )
        .subscribe();
  }
  
  void unsubscribeFromNewOrders() {
    if (_ordersChannel != null) {
      supabase.removeChannel(_ordersChannel!);
      print('🔔 تم إيقاف الاستماع للطلبات');
    }
  }

  List<RestaurantOrderModel> get pendingOrders {
    return _orders.where((o) => o.status == 'pending').toList();
  }

  List<RestaurantOrderModel> get activeOrders {
    return _orders.where((o) => ['preparing', 'ready', 'delivering'].contains(o.status)).toList();
  }

  List<RestaurantOrderModel> get completedOrders {
    return _orders.where((o) => ['delivered', 'cancelled'].contains(o.status)).toList();
  }

  int get pendingCount => pendingOrders.length;
  int get activeCount => activeOrders.length;
  int get completedCount => completedOrders.length;
  
  RestaurantOrderModel? getOrderById(String orderId) {
    try {
      return _orders.firstWhere((o) => o.id == orderId);
    } catch (e) {
      return null;
    }
  }
  
  void startPeriodicRefresh() {
    Future.delayed(const Duration(seconds: 30), () {
      if (_restaurantId != null) {
        fetchOrders();
        startPeriodicRefresh();
      }
    });
  }
  
  Future<void> fetchTodayOrders() async {
    if (_restaurantId == null) return;
    
    _isLoading = true;
    notifyListeners();

    try {
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final endOfDay = DateTime(today.year, today.month, today.day, 23, 59, 59);
      
      final response = await supabase
          .from('orders')
          .select('*, restaurants(name)')
          .eq('restaurant_id', _restaurantId!)
          .gte('created_at', startOfDay.toIso8601String())
          .lte('created_at', endOfDay.toIso8601String())
          .order('created_at', ascending: false);

      _orders = response.map((json) => RestaurantOrderModel.fromJson(json)).toList();
      print('✅ تم جلب ${_orders.length} طلب لليوم');
      
    } catch (e) {
      print('❌ Error fetching today orders: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  @override
  void dispose() {
    unsubscribeFromNewOrders();
    super.dispose();
  }
}