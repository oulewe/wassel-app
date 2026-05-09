import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/location_service.dart';
import '../../widgets/voice_search_button.dart';
import '../camera_search_screen.dart';

class RestaurantMenuScreen extends StatefulWidget {
  final String restaurantId;
  final String restaurantName;
  final double? restaurantLat;
  final double? restaurantLng;

  const RestaurantMenuScreen({
    super.key,
    required this.restaurantId,
    required this.restaurantName,
    this.restaurantLat,
    this.restaurantLng,
  });

  @override
  State<RestaurantMenuScreen> createState() => _RestaurantMenuScreenState();
}

class _RestaurantMenuScreenState extends State<RestaurantMenuScreen> {
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _menuItems = [];
  bool _isLoading = true;
  
  // ✅ متغيرات وقت التوصيل
  double _deliveryTime = 0;
  double _deliveryFee = 0;
  bool _calculating = true;

  @override
  void initState() {
    super.initState();
    _loadMenu();
    _calculateDeliveryInfo();
  }

  Future<void> _loadMenu() async {
    final response = await supabase
        .from('menu_items')
        .select()
        .eq('restaurant_id', widget.restaurantId);
    
    setState(() {
      _menuItems = List<Map<String, dynamic>>.from(response);
      _isLoading = false;
    });
  }

  // ✅ حساب وقت وسعر التوصيل
  Future<void> _calculateDeliveryInfo() async {
    final position = await LocationService.getCurrentLocation();
    if (position != null && widget.restaurantLat != null) {
      final userLocation = LatLng(position.latitude, position.longitude);
      final restaurantLocation = LatLng(widget.restaurantLat!, widget.restaurantLng!);
      
      final distance = LocationService.calculateDistance(userLocation, restaurantLocation);
      _deliveryTime = LocationService.estimateDeliveryTime(distance).toDouble();
      _deliveryFee = LocationService.estimateDeliveryFee(distance);
      
      setState(() => _calculating = false);
    } else {
      setState(() => _calculating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.restaurantName),
        backgroundColor: Colors.deepOrange,
        // ✅ إضافة شريط وقت التوصيل
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(40),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.deepOrange.shade50,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.access_time, size: 16, color: Colors.deepOrange),
                    const SizedBox(width: 4),
                    Text(
                      _calculating ? 'جاري الحساب...' : 'توصيل خلال ${_deliveryTime.toInt()} دقيقة',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
                Row(
                  children: [
                    const Icon(Icons.money, size: 16, color: Colors.deepOrange),
                    const SizedBox(width: 4),
                    Text(
                      _calculating ? 'جاري الحساب...' : 'رسوم التوصيل ${_deliveryFee.toStringAsFixed(2)} MRU',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.camera_alt),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CameraSearchScreen()),
              );
            },
            tooltip: 'تصوير وجبة',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _menuItems.isEmpty
              ? const Center(child: Text('لا توجد عناصر في القائمة'))
              : ListView.builder(
                  itemCount: _menuItems.length,
                  padding: const EdgeInsets.all(16),
                  itemBuilder: (context, index) {
                    final item = _menuItems[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        title: Text(item['name'] ?? ''),
                        subtitle: Text('${(item['price'] as num).toDouble().toStringAsFixed(2)} MRU'),
                        trailing: IconButton(
                          icon: const Icon(Icons.add_shopping_cart),
                          onPressed: () {
                            // إضافة إلى السلة
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('تم إضافة ${item['name']} إلى السلة'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}