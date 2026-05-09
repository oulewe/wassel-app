import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../services/route_optimization_service.dart';

class OptimizedRouteScreen extends StatefulWidget {
  final List<Map<String, dynamic>> orders;
  final LatLng startPoint;
  
  const OptimizedRouteScreen({
    super.key,
    required this.orders,
    required this.startPoint,
  });

  @override
  State<OptimizedRouteScreen> createState() => _OptimizedRouteScreenState();
}

class _OptimizedRouteScreenState extends State<OptimizedRouteScreen> {
  late List<LatLng> _optimizedRoute;
  final MapController _mapController = MapController();
  double _totalDistance = 0;
  int _estimatedTime = 0;

  @override
  void initState() {
    super.initState();
    
    // ✅ استخراج نقاط التوصيل
    final points = widget.orders.map((o) => LatLng(
      (o['latitude'] as num).toDouble(), 
      (o['longitude'] as num).toDouble()
    )).toList();
    
    // ✅ تصحيح ترتيب المعاملات: (startPoint, points)
    final optimizedRoute = RouteOptimizationService.optimizeRoute(
      widget.startPoint,  // نقطة البداية أولاً
      points,              // قائمة النقاط ثانياً
    );
    
    _optimizedRoute = optimizedRoute;
    
    // ✅ حساب المسافة الإجمالية والوقت المقدر
    _totalDistance = RouteOptimizationService.getTotalRouteDistance(optimizedRoute);
    _estimatedTime = RouteOptimizationService.estimateDeliveryTime(optimizedRoute);
  }

  @override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      title: const Text('المسار المحسن'),
      backgroundColor: Colors.deepOrange,
    ),
    body: Column(
      children: [
        // الخريطة
        Expanded(
          flex: 2,
          child: FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: widget.startPoint,
              initialZoom: 12,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.wassel.app',
              ),
              MarkerLayer(
                markers: [
                  // نقطة البداية (المطعم)
                  Marker(
                    width: 40,
                    height: 40,
                    point: widget.startPoint,
                    alignment: Alignment.center,
                    child: const Icon(Icons.restaurant, color: Colors.orange, size: 40),
                  ),
                  // نقاط التوصيل المرقمة
                  ..._optimizedRoute.asMap().entries.map((entry) {
                    return Marker(
                      width: 30,
                      height: 30,
                      point: entry.value,
                      alignment: Alignment.center,
                      child: CircleAvatar(
                        backgroundColor: Colors.deepOrange,
                        radius: 15,
                        child: Text('${entry.key + 1}', 
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    );
                  }),
                ],
              ),
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: [widget.startPoint, ..._optimizedRoute],
                    color: Colors.green,
                    strokeWidth: 4,
                  ),
                ],
              ),
            ],
          ),
        ),
        
        // معلومات المسار
        Container(
          padding: const EdgeInsets.all(12),
          color: Colors.white,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildInfoChip(
                icon: Icons.place,
                label: 'المسافة الإجمالية',
                value: RouteOptimizationService.getFormattedDistance(_totalDistance * 1000),
              ),
              _buildInfoChip(
                icon: Icons.access_time,
                label: 'الوقت المقدر',
                value: RouteOptimizationService.getEstimatedTimeString(_totalDistance),
              ),
              _buildInfoChip(
                icon: Icons.pin_drop,
                label: 'عدد الطلبات',
                value: '${widget.orders.length}',
              ),
            ],
          ),
        ),
        
        // ✅ قائمة الطلبات بالترتيب
        Expanded(
          flex: 1,
          child: Container(
            color: Colors.grey.shade100,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  color: Colors.deepOrange,
                  child: const Text(
                    'ترتيب التوصيل الأمثل',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: widget.orders.length,
                    itemBuilder: (context, index) {
                      final order = widget.orders[index];
                      final orderId = order['id'].toString();
                      // ✅ التحقق من طول النص قبل استخدام substring
                      final shortId = orderId.length > 8 ? orderId.substring(0, 8) : orderId;
                      
                      return Card(
                        margin: const EdgeInsets.all(8),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.deepOrange,
                            child: Text('${index + 1}',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ),
                          title: Text(
                            'طلب #$shortId',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(order['address'] ?? 'عنوان غير محدد'),
                          trailing: const Icon(Icons.location_on, color: Colors.deepOrange),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        
        // زر بدء التوصيل
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            height: 55,
            child: ElevatedButton.icon(
              onPressed: () {
                // عرض ملخص المسار قبل البدء
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('بدء التوصيل'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('المسافة الإجمالية: ${RouteOptimizationService.getFormattedDistance(_totalDistance * 1000)}'),
                        const SizedBox(height: 8),
                        Text('الوقت المقدر: ${RouteOptimizationService.getEstimatedTimeString(_totalDistance)}'),
                        const SizedBox(height: 8),
                        Text('عدد الطلبات: ${widget.orders.length}'),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('إلغاء'),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          Navigator.pop(context);
                        },
                        child: const Text('بدء', style: TextStyle(color: Colors.green)),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(Icons.delivery_dining),
              label: const Text('بدء التوصيل', style: TextStyle(fontSize: 18)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _buildInfoChip({
  required IconData icon,
  required String label,
  required String value,
}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.grey[100],
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        Icon(icon, size: 16, color: Colors.deepOrange),
        const SizedBox(width: 4),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 10, color: Colors.grey[600]),
            ),
            Text(
              value,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ],
    ),
  );
}
}