import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _activeOrders = [];
  bool _isLoading = true;
  bool _isOnline = false;

  @override
  void initState() {
    super.initState();
    _loadOrders();
    _subscribeToOrders();
  }

  Future<void> _loadOrders() async {
    final driverId = supabase.auth.currentUser?.id;
    if (driverId == null) return;

    final response = await supabase
        .from('orders')
        .select('*, restaurants(name, address, phone)')
        .eq('driver_id', driverId)
        .inFilter('status', ['ready', 'delivering']);

    setState(() {
      _activeOrders = List<Map<String, dynamic>>.from(response);
      _isLoading = false;
    });
  }

  void _subscribeToOrders() {
    final channel = supabase.channel('driver_orders');
    channel
        .on(RealtimeListenTypes.postgresChanges,
            ChannelFilter(
              event: 'INSERT',
              schema: 'public',
              table: 'orders',
            ), (payload) {
          _loadOrders();
        })
        .subscribe();
  }

  Future<void> _updateOrderStatus(String orderId, String status) async {
    await supabase
        .from('orders')
        .update({'status': status, 'updated_at': DateTime.now().toIso8601String()})
        .eq('id', orderId);

    _loadOrders();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة المندوب'),
        backgroundColor: Colors.deepOrange,
        actions: [
          Switch(
            value: _isOnline,
            onChanged: (value) {
              setState(() => _isOnline = value);
              // تحديث حالة المندوب في قاعدة البيانات
            },
            activeColor: Colors.green,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _activeOrders.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.delivery_dining, size: 80, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('لا توجد طلبات حالياً'),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _activeOrders.length,
                  itemBuilder: (context, index) {
                    final order = _activeOrders[index];
                    return _buildOrderCard(order);
                  },
                ),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order) {
    final restaurant = order['restaurants'] as Map<String, dynamic>?;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'طلب #${order['id'].toString().substring(0, 8)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: order['status'] == 'ready' ? Colors.green : Colors.orange,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    order['status'] == 'ready' ? 'جاهز' : 'قيد التوصيل',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('المطعم: ${restaurant?['name'] ?? ''}'),
            Text('العنوان: ${restaurant?['address'] ?? ''}'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      // فتح الخريطة للتوصيل
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange),
                    child: const Text('بدء التوصيل'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      await _updateOrderStatus(order['id'], 'delivered');
                    },
                    child: const Text('تسليم'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}