import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wassel_app/models/order_model.dart';

class OrderService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // إنشاء طلب جديد
  Future<OrderModel?> createOrder(OrderModel order) async {
    try {
      final response = await _supabase
          .from('orders')
          .insert(order.toJson())
          .select()
          .single();
      
      return OrderModel.fromJson(response);
    } catch (e) {
      print('❌ خطأ في إنشاء الطلب: $e');
      return null;
    }
  }

  // جلب طلبات العميل
  Future<List<OrderModel>> getCustomerOrders(String customerId) async {
    try {
      final response = await _supabase
          .from('orders')
          .select('''
            *,
            restaurants!inner (
              id,
              name,
              address,
              phone
            )
          ''')
          .eq('customer_id', customerId)
          .order('created_at', ascending: false);
      
      return response.map((json) => OrderModel.fromJson(json)).toList();
    } catch (e) {
      print('❌ خطأ في جلب طلبات العميل: $e');
      return [];
    }
  }

  // جلب طلبات المطعم
  Future<List<OrderModel>> getRestaurantOrders(String restaurantId) async {
    try {
      final response = await _supabase
          .from('orders')
          .select('''
            *,
            profiles!customer_id (
              name,
              phone
            )
          ''')
          .eq('restaurant_id', restaurantId)
          .order('created_at', ascending: false);
      
      return response.map((json) => OrderModel.fromJson(json)).toList();
    } catch (e) {
      print('❌ خطأ في جلب طلبات المطعم: $e');
      return [];
    }
  }

  // تحديث حالة الطلب
  Future<bool> updateOrderStatus(String orderId, String status) async {
    try {
      await _supabase
          .from('orders')
          .update({'status': status, 'updated_at': DateTime.now().toIso8601String()})
          .eq('id', orderId);
      
      print('✅ تم تحديث حالة الطلب $orderId إلى $status');
      return true;
    } catch (e) {
      print('❌ خطأ في تحديث حالة الطلب: $e');
      return false;
    }
  }

  // تحديث طريقة الدفع
  Future<bool> updatePaymentMethod(String orderId, String paymentMethod) async {
    try {
      await _supabase
          .from('orders')
          .update({
            'payment_method': paymentMethod,
            'updated_at': DateTime.now().toIso8601String()
          })
          .eq('id', orderId);
      
      print('✅ تم تحديث طريقة الدفع للطلب $orderId إلى $paymentMethod');
      return true;
    } catch (e) {
      print('❌ خطأ في تحديث طريقة الدفع: $e');
      return false;
    }
  }

  // تأكيد الدفع
  Future<bool> confirmPayment(String orderId) async {
    try {
      await _supabase
          .from('orders')
          .update({
            'payment_status': 'completed',
            'payment_date': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String()
          })
          .eq('id', orderId);
      
      print('✅ تم تأكيد دفع الطلب $orderId');
      return true;
    } catch (e) {
      print('❌ خطأ في تأكيد الدفع: $e');
      return false;
    }
  }

  // جلب تفاصيل طلب محدد
  Future<OrderModel?> getOrderDetails(String orderId) async {
    try {
      final response = await _supabase
          .from('orders')
          .select('''
            *,
            restaurants!inner (
              id,
              name,
              address,
              phone,
              latitude,
              longitude
            ),
            profiles!customer_id (
              name,
              phone
            ),
            order_items (
              *,
              menu_items (
                id,
                name,
                price,
                image_url
              )
            )
          ''')
          .eq('id', orderId)
          .single();
      
      return OrderModel.fromJson(response);
    } catch (e) {
      print('❌ خطأ في جلب تفاصيل الطلب: $e');
      return null;
    }
  }

  // إلغاء الطلب
  Future<bool> cancelOrder(String orderId, {String? reason}) async {
    try {
      await _supabase
          .from('orders')
          .update({
            'status': 'cancelled',
            'cancelled_at': DateTime.now().toIso8601String(),
            'cancellation_reason': reason,
            'updated_at': DateTime.now().toIso8601String()
          })
          .eq('id', orderId);
      
      print('✅ تم إلغاء الطلب $orderId');
      return true;
    } catch (e) {
      print('❌ خطأ في إلغاء الطلب: $e');
      return false;
    }
  }

  // الحصول على إحصائيات الطلبات لمطعم
  Future<Map<String, dynamic>> getOrderStatistics(String restaurantId) async {
    try {
      final response = await _supabase
          .from('orders')
          .select('status, total_price')
          .eq('restaurant_id', restaurantId);
      
      int totalOrders = response.length;
      double totalRevenue = 0;
      Map<String, int> statusCount = {};
      
      for (var order in response) {
        totalRevenue += (order['total_price'] as num?)?.toDouble() ?? 0;
        String status = order['status'] ?? 'unknown';
        statusCount[status] = (statusCount[status] ?? 0) + 1;
      }
      
      return {
        'total_orders': totalOrders,
        'total_revenue': totalRevenue,
        'status_counts': statusCount,
      };
    } catch (e) {
      print('❌ خطأ في جلب الإحصائيات: $e');
      return {
        'total_orders': 0,
        'total_revenue': 0,
        'status_counts': {},
      };
    }
  }

  // البحث عن الطلبات
  Future<List<OrderModel>> searchOrders({
    String? customerId,
    String? restaurantId,
    String? status,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      var query = _supabase.from('orders').select();
      
      if (customerId != null) {
        query = query.eq('customer_id', customerId);
      }
      if (restaurantId != null) {
        query = query.eq('restaurant_id', restaurantId);
      }
      if (status != null) {
        query = query.eq('status', status);
      }
      if (startDate != null) {
        query = query.gte('created_at', startDate.toIso8601String());
      }
      if (endDate != null) {
        query = query.lte('created_at', endDate.toIso8601String());
      }
      
      final response = await query.order('created_at', ascending: false);
      return response.map((json) => OrderModel.fromJson(json)).toList();
    } catch (e) {
      print('❌ خطأ في البحث عن الطلبات: $e');
      return [];
    }
  }
}