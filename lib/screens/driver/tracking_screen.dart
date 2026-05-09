import 'package:flutter/material.dart';
import 'package:wassel_app/services/tracking_service.dart';

class DriverTrackingScreen extends StatefulWidget {
  final String orderId;
  final String driverId;
  
  const DriverTrackingScreen({
    super.key,
    required this.orderId,
    required this.driverId,
  });

  @override
  State<DriverTrackingScreen> createState() => _DriverTrackingScreenState();
}

class _DriverTrackingScreenState extends State<DriverTrackingScreen> {
  final TrackingService _trackingService = TrackingService();
  bool _isSharing = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تتبع التوصيل'),
        backgroundColor: Colors.deepOrange,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _isSharing ? Icons.location_on : Icons.location_off,
              size: 80,
              color: _isSharing ? Colors.green : Colors.red,
            ),
            const SizedBox(height: 24),
            Text(
              _isSharing ? 'جاري مشاركة موقعك' : 'لم تبدأ مشاركة الموقع',
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 16),
            Text(
              'الطلب رقم: #\${widget.orderId.substring(0, 8)}',
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _isSharing ? null : () async {
                setState(() => _isSharing = true);
                await _trackingService.startSharingLocation(
                  widget.orderId,
                  widget.driverId,
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('بدأت مشاركة موقعك بنجاح')),
                );
              },
              icon: Icon(_isSharing ? Icons.check : Icons.play_arrow),
              label: Text(_isSharing ? 'جاري التتبع' : 'بدء التتبع'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepOrange,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
