import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../services/share_service.dart';
import '../../utils/currency_utils.dart';

class TrackSharedOrderScreen extends StatefulWidget {
  final String shareCode;
  
  const TrackSharedOrderScreen({super.key, required this.shareCode});

  @override
  State<TrackSharedOrderScreen> createState() => _TrackSharedOrderScreenState();
}

class _TrackSharedOrderScreenState extends State<TrackSharedOrderScreen> {
  final ShareService _shareService = ShareService();
  bool _isLoading = true;
  Map<String, dynamic>? _orderData;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadOrderData();
  }

  Future<void> _loadOrderData() async {
    final order = await _shareService.getOrderByShareCode(widget.shareCode);
    
    if (order != null) {
      setState(() {
        _orderData = order;
        _isLoading = false;
      });
    } else {
      setState(() {
        _errorMessage = 'رابط التتبع غير صالح أو منتهي الصلاحية';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('تتبع الطلب'),
          backgroundColor: Colors.deepOrange,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 80, color: Colors.red),
              const SizedBox(height: 16),
              Text(_errorMessage!, style: const TextStyle(fontSize: 18)),
            ],
          ),
        ),
      );
    }

    final restaurantLat = _orderData!['restaurants']['latitude'] as double? ?? 18.0837;
    final restaurantLng = _orderData!['restaurants']['longitude'] as double? ?? -15.9729;
    final restaurantLocation = LatLng(restaurantLat, restaurantLng);

    return Scaffold(
      appBar: AppBar(
        title: const Text('تتبع الطلب'),
        backgroundColor: Colors.deepOrange,
      ),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: restaurantLocation,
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
                    point: restaurantLocation,
                    alignment: Alignment.center,
                    child: const Icon(Icons.restaurant, color: Colors.orange, size: 40),
                  ),
                ],
              ),
            ],
          ),
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text('حالة الطلب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: _orderData!['status'] == 'delivered' ? Colors.green : Colors.orange,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _getStatusText(_orderData!['status']),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('المطعم: ${_orderData!['restaurants']['name']}'),
                    const SizedBox(height: 8),
                    Text('رقم الطلب: #${_orderData!['id'].substring(0, 8)}'),
                    const SizedBox(height: 8),
                    Text('الإجمالي: ${CurrencyUtils.format(_orderData!['total_price'] as double? ?? 0)}'),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'pending': return 'قيد الانتظار';
      case 'preparing': return 'جاري التحضير';
      case 'ready': return 'جاهز';
      case 'delivering': return 'قيد التوصيل';
      case 'delivered': return 'تم التوصيل';
      case 'cancelled': return 'ملغي';
      default: return status;
    }
  }
}