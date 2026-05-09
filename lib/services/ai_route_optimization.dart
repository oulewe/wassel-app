import 'dart:math';
import 'package:latlong2/latlong.dart';

class AIRouteOptimization {
  // ✅ حساب المسافة بين نقطتين باستخدام Haversine formula (بالكيلومتر)
  static double calculateDistance(LatLng point1, LatLng point2) {
    const double R = 6371; // نصف قطر الأرض بالكيلومتر
    
    final double lat1 = point1.latitude * pi / 180;
    final double lat2 = point2.latitude * pi / 180;
    final double deltaLat = (point2.latitude - point1.latitude) * pi / 180;
    final double deltaLng = (point2.longitude - point1.longitude) * pi / 180;
    
    final double a = 
        sin(deltaLat / 2) * sin(deltaLat / 2) +
        cos(lat1) * cos(lat2) * 
        sin(deltaLng / 2) * sin(deltaLng / 2);
    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    
    return R * c;
  }

  // ✅ حساب المسافة بين نقطتين (بالكيلومتر) - نسخة مبسطة
  static double calculateDistanceSimple(LatLng point1, LatLng point2) {
    final double latDiff = point2.latitude - point1.latitude;
    final double lngDiff = point2.longitude - point1.longitude;
    return sqrt(latDiff * latDiff + lngDiff * lngDiff) * 111.0; // 111 كم لكل درجة
  }

  // ✅ تجميع الطلبات بناءً على القرب (خوارزمية DBSCAN مبسطة)
  static List<List<Map<String, dynamic>>> groupOrdersByProximity(
    List<Map<String, dynamic>> orders,
    double radiusKm,
  ) {
    if (orders.isEmpty) return [];
    
    List<List<Map<String, dynamic>>> groups = [];
    List<bool> visited = List.filled(orders.length, false);
    
    for (int i = 0; i < orders.length; i++) {
      if (visited[i]) continue;
      
      List<Map<String, dynamic>> group = [];
      List<int> neighbors = [i];
      
      while (neighbors.isNotEmpty) {
        int current = neighbors.removeAt(0);
        if (visited[current]) continue;
        
        visited[current] = true;
        group.add(orders[current]);
        
        final LatLng currentPoint = LatLng(
          (orders[current]['latitude'] as num).toDouble(),
          (orders[current]['longitude'] as num).toDouble(),
        );
        
        for (int j = 0; j < orders.length; j++) {
          if (visited[j]) continue;
          
          final LatLng otherPoint = LatLng(
            (orders[j]['latitude'] as num).toDouble(),
            (orders[j]['longitude'] as num).toDouble(),
          );
          
          final distance = calculateDistance(currentPoint, otherPoint);
          if (distance <= radiusKm) {
            neighbors.add(j);
          }
        }
      }
      
      if (group.isNotEmpty) groups.add(group);
    }
    
    groups.sort((a, b) => b.length.compareTo(a.length));
    return groups;
  }

  // ✅ تحسين المسار بين نقاط متعددة (خوارزمية أقرب جار)
  static List<LatLng> optimizeRoute(LatLng start, List<LatLng> points) {
    if (points.isEmpty) return [start];
    
    List<LatLng> unvisited = List.from(points);
    List<LatLng> route = [start];
    LatLng current = start;
    
    while (unvisited.isNotEmpty) {
      int nearestIndex = 0;
      double minDistance = calculateDistance(current, unvisited[0]);
      
      for (int i = 1; i < unvisited.length; i++) {
        double distance = calculateDistance(current, unvisited[i]);
        if (distance < minDistance) {
          minDistance = distance;
          nearestIndex = i;
        }
      }
      
      current = unvisited[nearestIndex];
      route.add(current);
      unvisited.removeAt(nearestIndex);
    }
    
    return route;
  }

  // ✅ تقدير وقت التوصيل (بالدقائق)
  static int estimateDeliveryTime(List<LatLng> route, double avgSpeedKmh) {
    double totalDistance = 0;
    for (int i = 0; i < route.length - 1; i++) {
      totalDistance += calculateDistance(route[i], route[i + 1]);
    }
    return (totalDistance / avgSpeedKmh * 60).round();
  }
}