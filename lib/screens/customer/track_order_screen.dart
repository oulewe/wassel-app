import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:location/location.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/tracking_service.dart';
import '../../services/share_service.dart';
import '../../services/location_service.dart';
import '../../services/ai_route_optimization.dart';

class TrackOrderScreen extends StatefulWidget {
  final String orderId;
  final double restaurantLat;
  final double restaurantLng;
  
  const TrackOrderScreen({
    super.key,
    required this.orderId,
    required this.restaurantLat,
    required this.restaurantLng,
  });

  @override
  State<TrackOrderScreen> createState() => _TrackOrderScreenState();
}

class _TrackOrderScreenState extends State<TrackOrderScreen> {
  final MapController _mapController = MapController();
  final Location _location = Location();
  final TrackingService _trackingService = TrackingService();
  final ShareService _shareService = ShareService();
  LatLng? _currentLocation;
  late LatLng _restaurantLocation;
  LatLng? _driverLocation;
  Stream<Map<String, dynamic>>? _driverLocationStream;
  
  double _estimatedTime = 0;
  double _distance = 0;
  String _orderStatus = 'pending';
  
  // ✅ متغير المؤقت
  Timer? _locationTimer;

  @override
  void initState() {
    super.initState();
    _restaurantLocation = LatLng(widget.restaurantLat, widget.restaurantLng);
    _checkPermissions();
    _listenToDriverLocation();
    _getOrderStatus();
    _startLocationUpdates(); // ✅ بدء تحديث الموقع
  }

  void _startLocationUpdates() {
    _locationTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      _updateDriverLocation();
    });
  }

  Future<void> _updateDriverLocation() async {
    final position = await LocationService.getCurrentLocation();
    if (position != null && mounted) {
      final supabase = Supabase.instance.client;
      await supabase.from('driver_locations').upsert({
        'order_id': widget.orderId,
        'latitude': position.latitude,
        'longitude': position.longitude,
        'updated_at': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<void> _getOrderStatus() async {
    final supabase = Supabase.instance.client;
    final response = await supabase
        .from('orders')
        .select('status')
        .eq('id', widget.orderId)
        .maybeSingle();
    
    if (response != null && mounted) {
      setState(() {
        _orderStatus = response['status'] ?? 'pending';
      });
    }
  }

  void _listenToDriverLocation() {
    _driverLocationStream = _trackingService.listenToDriverLocation(widget.orderId);
    _driverLocationStream?.listen((data) {
      if (mounted) {
        if (data.isNotEmpty && data['latitude'] != null && data['longitude'] != null) {
          try {
            final lat = (data['latitude'] as num).toDouble();
            final lng = (data['longitude'] as num).toDouble();
            setState(() {
              _driverLocation = LatLng(lat, lng);
              _calculateDistanceAndTime();
            });
            _fitAllBounds();
          } catch (e) {
            debugPrint('خطأ في تحويل الإحداثيات: $e');
          }
        }
      }
    });
  }

  void _calculateDistanceAndTime() {
    if (_driverLocation != null && _currentLocation != null) {
      _distance = AIRouteOptimization.calculateDistance(
        _driverLocation!,
        _currentLocation!,
      );
      _estimatedTime = (_distance / 30 * 60).toDouble();
    }
  }

  void _fitAllBounds() {
    try {
      List<LatLng> points = [_restaurantLocation];
      if (_currentLocation != null) points.add(_currentLocation!);
      if (_driverLocation != null) points.add(_driverLocation!);
      
      if (points.length == 1) {
        _mapController.move(_restaurantLocation, 14);
      } else {
        final bounds = LatLngBounds.fromPoints(points);
        _mapController.fitCamera(CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(50)));
      }
    } catch (e) {
      debugPrint('خطأ في fitAllBounds: $e');
      _mapController.move(_restaurantLocation, 14);
    }
  }

  Future<void> _shareOrderLocation() async {
    final shareLink = await _shareService.createShareLink(widget.orderId);
    
    if (shareLink != null) {
      await Share.share(
        'انضم لتتبع طلبي مع Wassel: $shareLink',
        subject: 'تتبع طلبي',
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('حدث خطأ في إنشاء رابط المشاركة')),
      );
    }
  }

  Future<void> _checkPermissions() async {
    if (kIsWeb) {
      debugPrint('🕸️ التشغيل على الويب');
      try {
        await _location.requestPermission();
        _getCurrentLocation();
      } catch (e) {
        debugPrint('⚠️ خطأ: $e');
        _getCurrentLocation();
      }
      return;
    }
    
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
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    try {
      if (kIsWeb) {
        setState(() {
          _currentLocation = LatLng(18.0900, -15.9650);
        });
        _fitAllBounds();
        return;
      }
      
      final locationData = await _location.getLocation();
      setState(() {
        _currentLocation = LatLng(locationData.latitude!, locationData.longitude!);
      });
      _fitAllBounds();
    } catch (e) {
      debugPrint('❌ خطأ في جلب الموقع: $e');
      if (kIsWeb) {
        setState(() {
          _currentLocation = LatLng(18.0900, -15.9650);
        });
        _fitAllBounds();
      }
    }
  }

  String _getOrderStatusText() {
    switch (_orderStatus) {
      case 'pending': return 'قيد الانتظار';
      case 'preparing': return 'جاري التحضير';
      case 'ready': return 'جاهز للتوصيل';
      case 'delivering': return 'جاري التوصيل';
      case 'delivered': return 'تم التوصيل';
      case 'cancelled': return 'ملغي';
      default: return 'قيد التحضير';
    }
  }

  Color _getOrderStatusColor() {
    switch (_orderStatus) {
      case 'pending': return Colors.orange;
      case 'preparing': return Colors.blue;
      case 'ready': return Colors.green;
      case 'delivering': return Colors.purple;
      case 'delivered': return Colors.teal;
      case 'cancelled': return Colors.red;
      default: return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تتبع الطلب'),
        backgroundColor: Colors.deepOrange,
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _shareOrderLocation,
            tooltip: 'مشاركة',
          ),
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: _fitAllBounds,
            tooltip: 'موقعي',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 2,
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _restaurantLocation,
                initialZoom: 13,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.wassel.app',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      width: 40,
                      height: 40,
                      point: _restaurantLocation,
                      alignment: Alignment.center,
                      child: const Icon(Icons.restaurant, color: Colors.orange, size: 40),
                    ),
                    if (_currentLocation != null)
                      Marker(
                        width: 40,
                        height: 40,
                        point: _currentLocation!,
                        alignment: Alignment.center,
                        child: const Icon(Icons.person_pin_circle, color: Colors.blue, size: 40),
                      ),
                    if (_driverLocation != null)
                      Marker(
                        width: 40,
                        height: 40,
                        point: _driverLocation!,
                        alignment: Alignment.center,
                        child: const Icon(Icons.delivery_dining, color: Colors.green, size: 40),
                      ),
                  ],
                ),
                PolylineLayer(
                  polylines: [
                    if (_driverLocation != null)
                      Polyline(
                        points: [_restaurantLocation, _driverLocation!],
                        color: Colors.orange,
                        strokeWidth: 3,
                      ),
                    if (_driverLocation != null && _currentLocation != null)
                      Polyline(
                        points: [_driverLocation!, _currentLocation!],
                        color: Colors.green,
                        strokeWidth: 3,
                      ),
                    if (_currentLocation != null && _driverLocation == null)
                      Polyline(
                        points: [_restaurantLocation, _currentLocation!],
                        color: Colors.blue,
                        strokeWidth: 3,
                      ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 10)],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'حالة الطلب',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color: _getOrderStatusColor().withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _getOrderStatusText(),
                        style: TextStyle(color: _getOrderStatusColor()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildInfoCard(
                      icon: Icons.location_on,
                      label: 'المسافة المتبقية',
                      value: _distance > 0 ? '${_distance.toStringAsFixed(1)} كم' : 'جاري الحساب...',
                    ),
                    _buildInfoCard(
                      icon: Icons.access_time,
                      label: 'الوقت المتبقي',
                      value: _estimatedTime > 0 ? '${_estimatedTime.toInt()} دقيقة' : 'جاري الحساب...',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.receipt, color: Colors.deepOrange),
                      const SizedBox(width: 8),
                      Text(
                        'رقم الطلب: #${widget.orderId.substring(0, widget.orderId.length > 8 ? 8 : widget.orderId.length)}',
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (_driverLocation != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.delivery_dining, color: Colors.green),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'المندوب في الطريق إليك',
                            style: const TextStyle(color: Colors.green),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.deepOrange),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    super.dispose();
  }
}