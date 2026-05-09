import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:wassel_app/models/order_model.dart';
import 'package:intl/intl.dart';

class OrderTrackingScreen extends StatefulWidget {
  final OrderModel order;
  const OrderTrackingScreen({super.key, required this.order});

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  late List<Map<String, dynamic>> _statusSteps;
  
  @override
  void initState() {
    super.initState();
    _initStatusSteps();
  }
  
  void _initStatusSteps() {
    _statusSteps = [
      {'status': 'pending', 'label': 'تم الاستلام', 'icon': Icons.receipt, 'time': widget.order.createdAt},
      {'status': 'preparing', 'label': 'جاري التحضير', 'icon': Icons.kitchen, 'time': null},
      {'status': 'ready', 'label': 'جاهز للتوصيل', 'icon': Icons.check_circle_outline, 'time': null},
      {'status': 'delivering', 'label': 'في الطريق', 'icon': Icons.delivery_dining, 'time': null},
      {'status': 'delivered', 'label': 'تم التوصيل', 'icon': Icons.check_circle, 'time': null},
    ];
  }
  
  int _getCurrentStep() {
    switch (widget.order.status) {
      case 'pending': return 0;
      case 'preparing': return 1;
      case 'ready': return 2;
      case 'delivering': return 3;
      case 'delivered': return 4;
      default: return 0;
    }
  }
  
  String _formatTime(DateTime? time) {
    if (time == null) return '--:--';
    return DateFormat('HH:mm').format(time);
  }

  String getStatusTextAr() {
    switch (widget.order.status) {
      case 'pending': return 'في انتظار الموافقة';
      case 'preparing': return 'جاري التحضير';
      case 'ready': return 'جاهز للتوصيل';
      case 'delivering': return 'في الطريق إليك';
      case 'delivered': return 'تم التوصيل';
      case 'cancelled': return 'ملغي';
      default: return widget.order.status;
    }
  }
  
  @override
  Widget build(BuildContext context) {
    final currentStep = _getCurrentStep();
    final isDelivered = widget.order.status == 'delivered';
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('تتبع الطلب'),
        centerTitle: true,
        backgroundColor: Colors.deepPurple,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              height: 250,
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.3), spreadRadius: 2, blurRadius: 5)],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: FlutterMap(
                  options: MapOptions(initialCenter: LatLng(18.0857, -15.9785), initialZoom: 12),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.wassel.app',
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('رقم الطلب: #\${widget.order.id.substring(0, 8)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(color: isDelivered ? Colors.green : Colors.orange, borderRadius: BorderRadius.circular(20)),
                            child: Text(getStatusTextAr(), style: const TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text('المبلغ الإجمالي: \MRU\${widget.order.totalPrice.toStringAsFixed(2)}'),
                      Text('عنوان التوصيل: \${widget.order.address}'),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Text('حالة الطلب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 20),
                      Row(
                        children: List.generate(4, (index) => Expanded(
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(
                              color: index < currentStep ? Colors.deepPurple : Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        )),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildStep('تم\nالاستلام', 0, currentStep),
                          _buildStep('جاري\nالتحضير', 1, currentStep),
                          _buildStep('جاهز\nللتوصيل', 2, currentStep),
                          _buildStep('تم\nالتوصيل', 3, currentStep),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildStep(String label, int stepIndex, int currentStep) {
    final isActive = stepIndex <= currentStep;
    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(shape: BoxShape.circle, color: isActive ? Colors.deepPurple : Colors.grey.shade300),
          child: Icon(
            stepIndex == 0 ? Icons.receipt : stepIndex == 1 ? Icons.kitchen : stepIndex == 2 ? Icons.check_circle_outline : Icons.check_circle,
            color: Colors.white,
            size: 20,
          ),
        ),
        const SizedBox(height: 8),
        Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: isActive ? Colors.deepPurple : Colors.grey)),
      ],
    );
  }
}
