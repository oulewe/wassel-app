import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

class LocationService {
  
  // ==================== الأذونات والموقع الأساسي ====================
  
  // ✅ طلب الإذن بالموقع
  static Future<bool> requestPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      return false;
    }
    
    return true;
  }

  // ✅ الحصول على الموقع بدقة عالية (باستخدام Position)
  static Future<Position?> getCurrentPosition({bool highAccuracy = true}) async {
    try {
      bool hasPermission = await requestPermission();
      if (!hasPermission) return null;
      
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;
      
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: highAccuracy ? LocationAccuracy.best : LocationAccuracy.medium,
        locationSettings: const LocationSettings(
          timeLimit: Duration(seconds: 10),
        ),
      );
      
      return position;
    } catch (e) {
      print('Error getting location: $e');
      return null;
    }
  }

  // ✅ الحصول على الموقع (باستخدام LatLng)
  static Future<LatLng?> getCurrentLocation({bool highAccuracy = true}) async {
    final position = await getCurrentPosition(highAccuracy: highAccuracy);
    if (position == null) return null;
    return LatLng(position.latitude, position.longitude);
  }

  // ✅ عرض حوار للمستخدم لطلب الموقع
  static Future<Position?> showLocationDialog(BuildContext context) async {
    Position? position = await getCurrentPosition();
    
    if (position != null) return position;
    
    bool? tryAgain = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تحديد الموقع'),
        content: const Text('لم نتمكن من تحديد موقعك. هل تريد المحاولة مرة أخرى؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('لا')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('نعم')),
        ],
      ),
    );
    
    if (tryAgain == true) return await getCurrentPosition();
    return null;
  }

  // ==================== حساب المسافات ====================
  
  // ✅ حساب المسافة بين نقطتين (بالمتر) - باستخدام الإحداثيات
  static double calculateDistanceInMeters(double lat1, double lng1, double lat2, double lng2) {
    return Geolocator.distanceBetween(lat1, lng1, lat2, lng2);
  }

  // ✅ حساب المسافة بين نقطتين (بالكيلومتر) - باستخدام LatLng
  static double calculateDistance(LatLng point1, LatLng point2) {
    if (point1 == null || point2 == null) return 0;
    return Geolocator.distanceBetween(
      point1.latitude, point1.longitude,
      point2.latitude, point2.longitude,
    ) / 1000; // تحويل إلى كيلومتر
  }

  // ✅ حساب المسافة بالكيلومتر (منسقة)
  static String getFormattedDistance(double lat1, double lng1, double lat2, double lng2) {
    double distanceInMeters = calculateDistanceInMeters(lat1, lng1, lat2, lng2);
    
    if (distanceInMeters < 1000) {
      return '${distanceInMeters.toStringAsFixed(0)} متر';
    } else {
      double distanceInKm = distanceInMeters / 1000;
      return '${distanceInKm.toStringAsFixed(1)} كم';
    }
  }

  // ==================== وقت التوصيل وسعره ====================
  
  // ✅ تقدير وقت التوصيل (بالدقائق) - مع التحقق من القيم الصالحة
  static int estimateDeliveryTime(double distanceKm) {
    if (distanceKm == null || distanceKm <= 0 || distanceKm.isInfinite) {
      return 15; // قيمة افتراضية 15 دقيقة
    }
    const double avgSpeedKmh = 30; // 30 كم/ساعة
    return (distanceKm / avgSpeedKmh * 60).round();
  }

  // ✅ تقدير سعر التوصيل - مع التحقق من القيم الصالحة
  static double estimateDeliveryFee(double distanceKm) {
    if (distanceKm == null || distanceKm <= 0 || distanceKm.isInfinite) {
      return 2.00; // قيمة افتراضية
    }
    return 2.00 + (distanceKm * 0.5);
  }

  // ==================== جلب المطاعم القريبة ====================
  
  // ✅ جلب المطاعم القريبة (ضمن نطاق معين)
  static Future<List<Map<String, dynamic>>> getNearbyRestaurants(
    double lat,
    double lng,
    double radiusKm,
    List<Map<String, dynamic>> allRestaurants,
  ) async {
    return allRestaurants.where((restaurant) {
      final restaurantLat = restaurant['latitude'] as double?;
      final restaurantLng = restaurant['longitude'] as double?;
      
      if (restaurantLat == null || restaurantLng == null) return false;
      
      final distance = calculateDistanceInMeters(lat, lng, restaurantLat, restaurantLng);
      return distance <= radiusKm * 1000;
    }).toList();
  }

  // ==================== تحويل الإحداثيات إلى عنوان ====================
  
  // ✅ تحويل الإحداثيات إلى عنوان مفصل
  static Future<String> getAddressFromLatLng(Position position) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;
        String street = place.street ?? '';
        String city = place.locality ?? '';
        String country = place.country ?? '';
        
        if (street.isNotEmpty && city.isNotEmpty) {
          return '$street، $city';
        } else if (city.isNotEmpty) {
          return city;
        } else if (country.isNotEmpty) {
          return country;
        } else {
          return '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}';
        }
      }
      return '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}';
    } catch (e) {
      return '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}';
    }
  }

  // ✅ الحصول على عنوان مختصر (للشاشات الصغيرة)
  static Future<String> getShortAddress(Position position) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;
        String street = place.street ?? '';
        String city = place.locality ?? '';
        
        if (street.isNotEmpty && city.isNotEmpty) {
          return '$street، $city';
        } else if (city.isNotEmpty) {
          return city;
        } else {
          return 'موقعي الحالي';
        }
      }
      return 'موقعي الحالي';
    } catch (e) {
      return 'موقعي الحالي';
    }
  }

  // ==================== تتبع الموقع (للمندوب) ====================
  
  // ✅ مراقبة تغييرات الموقع (للمندوب)
  static Stream<Position> getLocationStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 10, // تحديث كل 10 متر
      ),
    );
  }

  // ==================== أدوات مساعدة ====================
  
  // ✅ التحقق مما إذا كان الموقع مفعلاً
  static Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  // ✅ فتح إعدادات الموقع
  static Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }

  // ✅ التحقق من الأذونات
  static Future<LocationPermission> checkPermission() async {
    return await Geolocator.checkPermission();
  }
}