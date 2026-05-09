import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'ai_route_optimization.dart';

class RouteOptimizationService {
  final supabase = Supabase.instance.client;
  
  // ✅ حساب المسافة بين نقطتين (بالمتر) باستخدام Geolocator
  static double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
  }
  
  // ✅ حساب المسافة بين نقطتين باستخدام LatLng (بالكيلومتر)
  static double calculateDistanceLatLng(LatLng point1, LatLng point2) {
    return AIRouteOptimization.calculateDistance(point1, point2);
  }
  
  // ✅ تجميع الطلبات حسب المنطقة (خوارزمية متقدمة)
  static List<List<Map<String, dynamic>>> groupOrdersByProximity(
    List<Map<String, dynamic>> orders,
    double radiusKm,
  ) {
    return AIRouteOptimization.groupOrdersByProximity(orders, radiusKm);
  }
  
  // ✅ تجميع الطلبات حسب المنطقة (الطريقة القديمة - للتوافق)
  static Map<int, List<Map<String, dynamic>>> groupOrdersByProximityLegacy(
    List<Map<String, dynamic>> orders,
    double maxDistanceInMeters,
  ) {
    Map<int, List<Map<String, dynamic>>> groups = {};
    List<bool> assigned = List.filled(orders.length, false);
    int groupId = 0;
    
    for (int i = 0; i < orders.length; i++) {
      if (assigned[i]) continue;
      
      groups[groupId] = [orders[i]];
      assigned[i] = true;
      
      for (int j = i + 1; j < orders.length; j++) {
        if (assigned[j]) continue;
        
        double distance = calculateDistance(
          orders[i]['latitude'],
          orders[i]['longitude'],
          orders[j]['latitude'],
          orders[j]['longitude'],
        );
        
        if (distance <= maxDistanceInMeters) {
          groups[groupId]!.add(orders[j]);
          assigned[j] = true;
        }
      }
      groupId++;
    }
    
    return groups;
  }
  
  // ✅ ترتيب المسار الأمثل (خوارزمية أقرب جار)
  static List<LatLng> optimizeRoute(LatLng start, List<LatLng> points) {
    return AIRouteOptimization.optimizeRoute(start, points);
  }
  
  // ✅ تقدير وقت التوصيل
  static int estimateDeliveryTime(List<LatLng> route, {double avgSpeedKmh = 30}) {
    return AIRouteOptimization.estimateDeliveryTime(route, avgSpeedKmh);
  }
  
  // ✅ جلب طلبات معلقة مع إحداثيات حقيقية
  Future<List<Map<String, dynamic>>> getPendingOrdersWithLocation(String restaurantId) async {
    try {
      final response = await supabase
          .from('orders')
          .select('id, address, latitude, longitude, user_id, total_price')
          .eq('restaurant_id', restaurantId)
          .eq('status', 'pending');
      
      if (response.isEmpty) {
        return [];
      }
      
      return response.map((order) => {
        'id': order['id'],
        'address': order['address'] ?? 'عنوان غير محدد',
        'latitude': (order['latitude'] as num?)?.toDouble() ?? 18.0900,
        'longitude': (order['longitude'] as num?)?.toDouble() ?? -15.9700,
        'user_id': order['user_id'],
        'total_price': (order['total_price'] as num?)?.toDouble() ?? 0,
      }).toList();
    } catch (e) {
      print('❌ خطأ في جلب الطلبات: $e');
      return _getMockOrders();
    }
  }
  
  // ✅ بيانات تجريبية (للتطوير والاختبار)
  List<Map<String, dynamic>> _getMockOrders() {
    return [
      {
        'id': 'order_1',
        'address': 'شارع النصر، نواكشوط',
        'latitude': 18.0900,
        'longitude': -15.9700,
        'user_id': 'user_1',
        'total_price': 1200,
      },
      {
        'id': 'order_2',
        'address': 'شارع التحرير، نواكشوط',
        'latitude': 18.0950,
        'longitude': -15.9650,
        'user_id': 'user_2',
        'total_price': 850,
      },
      {
        'id': 'order_3',
        'address': 'شارع الاستقلال، نواكشوط',
        'latitude': 18.0850,
        'longitude': -15.9750,
        'user_id': 'user_3',
        'total_price': 2300,
      },
      {
        'id': 'order_4',
        'address': 'شارع الجمهورية، نواكشوط',
        'latitude': 18.0880,
        'longitude': -15.9680,
        'user_id': 'user_4',
        'total_price': 600,
      },
      {
        'id': 'order_5',
        'address': 'شارع السعادة، نواكشوط',
        'latitude': 18.0920,
        'longitude': -15.9720,
        'user_id': 'user_5',
        'total_price': 1500,
      },
    ];
  }
  
  // ✅ إنشاء مجموعة طلبات في قاعدة البيانات
  Future<String?> createOrderGroup(List<Map<String, dynamic>> orders, String areaName) async {
    try {
      final groupCode = _generateGroupCode();
      
      await supabase.from('order_groups').insert({
        'group_code': groupCode,
        'area_name': areaName,
        'orders': orders.map((o) => o['id']).toList(),
        'created_at': DateTime.now().toIso8601String(),
        'status': 'pending',
      });
      
      for (var order in orders) {
        await supabase
            .from('orders')
            .update({'status': 'grouped', 'group_code': groupCode})
            .eq('id', order['id']);
      }
      
      return groupCode;
    } catch (e) {
      print('❌ خطأ في إنشاء مجموعة الطلبات: $e');
      return 'GROUP_${DateTime.now().millisecondsSinceEpoch}';
    }
  }
  
  // ✅ إنشاء كود مجموعة عشوائي
  String _generateGroupCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return String.fromCharCodes(
      Iterable.generate(6, (_) => chars.codeUnitAt(random.nextInt(chars.length)))
    );
  }
  
  // ✅ حساب الوقت المتوقع للتوصيل بناءً على المسافة
  static String getEstimatedTimeString(double distanceInKm) {
    const avgSpeed = 30;
    final minutes = (distanceInKm / avgSpeed * 60).round();
    
    if (minutes < 1) return 'أقل من دقيقة';
    if (minutes < 60) return '$minutes دقيقة';
    return '${(minutes / 60).floor()} ساعة و ${minutes % 60} دقيقة';
  }
  
  // ✅ تنسيق المسافة بشكل مقروء
  static String getFormattedDistance(double distanceInMeters) {
    if (distanceInMeters < 1000) {
      return '${distanceInMeters.toStringAsFixed(0)} متر';
    } else {
      final distanceInKm = distanceInMeters / 1000;
      return '${distanceInKm.toStringAsFixed(1)} كم';
    }
  }
  
  // ✅ حساب المسافة الإجمالية للمسار
  static double getTotalRouteDistance(List<LatLng> route) {
    double total = 0;
    for (int i = 0; i < route.length - 1; i++) {
      total += AIRouteOptimization.calculateDistance(route[i], route[i + 1]);
    }
    return total;
  }
  
  // ✅ الحصول على أفضل مندوب للتوصيل
  Future<Map<String, dynamic>?> getBestDriverForRoute(List<LatLng> route) async {
    try {
      final drivers = await supabase
          .from('driver_locations')
          .select('driver_id, latitude, longitude, status')
          .eq('status', 'available');
      
      if (drivers.isEmpty) return null;
      
      final startPoint = route.first;
      Map<String, dynamic>? bestDriver;
      double minDistance = double.infinity;
      
      for (var driver in drivers) {
        final driverPoint = LatLng(
          (driver['latitude'] as num).toDouble(),
          (driver['longitude'] as num).toDouble(),
        );
        final distance = AIRouteOptimization.calculateDistance(startPoint, driverPoint);
        
        if (distance < minDistance) {
          minDistance = distance;
          bestDriver = driver;
        }
      }
      
      return bestDriver;
    } catch (e) {
      print('❌ خطأ في جلب المندوبين: $e');
      return null;
    }
  }
}