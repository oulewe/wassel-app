import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:location/location.dart';

class TrackingService {
  final supabase = Supabase.instance.client;
  final Location _location = Location();
  RealtimeChannel? _trackingChannel;
  
  // بدء مشاركة الموقع (للمندوب)
  Future<void> startSharingLocation(String orderId, String driverId) async {
    // طلب إذن الموقع
    bool serviceEnabled = await _location.serviceEnabled();
    if (!serviceEnabled) {
      serviceEnabled = await _location.requestService();
      if (!serviceEnabled) return;
    }
    
    PermissionStatus permissionGranted = await _location.hasPermission();
    if (permissionGranted == PermissionStatus.denied) {
      permissionGranted = await _location.requestPermission();
      if (permissionGranted != PermissionStatus.granted) return;
    }
    
    // تحديث الموقع كل 5 ثوانٍ
    _location.onLocationChanged.listen((LocationData location) async {
      if (location.latitude != null && location.longitude != null) {
        await supabase.from('delivery_tracking').upsert({
          'order_id': orderId,
          'driver_id': driverId,
          'latitude': location.latitude,
          'longitude': location.longitude,
          'last_update': DateTime.now().toIso8601String(),
        });
      }
    });
  }
  
  // الاستماع لتحديثات الموقع (للعميل)
  Stream<Map<String, dynamic>> listenToDriverLocation(String orderId) {
    return supabase
        .from('delivery_tracking')
        .stream(primaryKey: ['order_id'])
        .eq('order_id', orderId)
        .map((data) {
          // ✅ التحقق من وجود بيانات قبل محاولة الوصول إلى first
          if (data.isEmpty) {
            return <String, dynamic>{}; // إرجاع خريطة فارغة
          }
          return data.first;
        });
  }
  
  // الحصول على آخر موقع للمندوب
  Future<Map<String, dynamic>?> getDriverLocation(String orderId) async {
    final response = await supabase
        .from('delivery_tracking')
        .select()
        .eq('order_id', orderId)
        .maybeSingle();
    return response;
  }
}
