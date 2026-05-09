import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/location_service.dart';
import '../../services/ai_route_optimization.dart';
import 'restaurant_menu_screen.dart';

class NearbyRestaurantsScreen extends StatefulWidget {
  const NearbyRestaurantsScreen({super.key});

  @override
  State<NearbyRestaurantsScreen> createState() => _NearbyRestaurantsScreenState();
}

class _NearbyRestaurantsScreenState extends State<NearbyRestaurantsScreen> {
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _restaurants = [];
  List<Map<String, dynamic>> _nearbyRestaurants = [];
  LatLng? _currentLocation;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final position = await LocationService.getCurrentLocation();
    if (position != null) {
      setState(() {
        _currentLocation = LatLng(position.latitude, position.longitude);
      });
    }
    await _loadRestaurants();
  }

  Future<void> _loadRestaurants() async {
    final response = await supabase.from('restaurants').select();
    final allRestaurants = List<Map<String, dynamic>>.from(response);
    
    if (_currentLocation != null) {
      final restaurantsWithDistance = allRestaurants.map((restaurant) {
        final lat = restaurant['latitude'] as double?;
        final lng = restaurant['longitude'] as double?;
        double distance = double.infinity;
        
        if (lat != null && lng != null) {
          distance = LocationService.calculateDistance(
            _currentLocation!,
            LatLng(lat, lng),
          );
        }
        
        return {
          ...restaurant,
          'distance_km': distance,
          'distance_text': _getDistanceText(distance),
          'delivery_time': LocationService.estimateDeliveryTime(distance),
          'delivery_fee': LocationService.estimateDeliveryFee(distance),
        };
      }).toList()
        ..sort((a, b) => (a['distance_km'] as double).compareTo(b['distance_km'] as double));
      
      setState(() {
        _nearbyRestaurants = restaurantsWithDistance;
        _restaurants = restaurantsWithDistance;
        _isLoading = false;
      });
    }
  }

  String _getDistanceText(double km) {
    if (km < 1) return '${(km * 1000).toInt()} متر';
    return '${km.toStringAsFixed(1)} كم';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('مطاعم قريبة منك'),
        backgroundColor: Colors.deepOrange,
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: _loadData,
            tooltip: 'تحديث الموقع',
          ),
        ],
      ),
      body: _nearbyRestaurants.isEmpty
          ? const Center(child: Text('لا توجد مطاعم قريبة'))
          : ListView.builder(
              itemCount: _nearbyRestaurants.length,
              padding: const EdgeInsets.all(12),
              itemBuilder: (context, index) {
                final restaurant = _nearbyRestaurants[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RestaurantMenuScreen(
                            restaurantId: restaurant['id'],
                            restaurantName: restaurant['name'],
                            restaurantLat: restaurant['latitude'] as double?,
                            restaurantLng: restaurant['longitude'] as double?,
                          ),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  restaurant['name'] ?? '',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.deepOrange.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on,
                                      size: 14,
                                      color: Colors.deepOrange,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      restaurant['distance_text'],
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.deepOrange,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(restaurant['category'] ?? 'مطعم'),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _buildInfoChip(
                                icon: Icons.access_time,
                                label: 'وقت التوصيل',
                                value: '${restaurant['delivery_time']} دقيقة',
                              ),
                              const SizedBox(width: 12),
                              _buildInfoChip(
                                icon: Icons.money,
                                label: 'رسوم التوصيل',
                                value: '${(restaurant['delivery_fee'] as double).toStringAsFixed(2)} MRU',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: Colors.grey[600]),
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
      ),
    );
  }
}