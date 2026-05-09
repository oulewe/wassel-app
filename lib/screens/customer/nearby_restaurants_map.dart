import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wassel_app/screens/customer/menu_page.dart';
import 'package:wassel_app/services/location_service.dart';
import 'package:wassel_app/services/ai_route_optimization.dart';

class NearbyRestaurantsMap extends StatefulWidget {
  const NearbyRestaurantsMap({super.key});

  @override
  State<NearbyRestaurantsMap> createState() => _NearbyRestaurantsMapState();
}

class _NearbyRestaurantsMapState extends State<NearbyRestaurantsMap> {
  final supabase = Supabase.instance.client;
  final MapController _mapController = MapController();
  List<Map<String, dynamic>> _restaurants = [];
  LatLng? _currentLocation;
  bool _isLoading = true;
  List<Map<String, dynamic>> _nearbyRestaurants = [];

  @override
  void initState() {
    super.initState();
    _getLocationAndRestaurants();
  }

  Future<void> _getLocationAndRestaurants() async {
    final position = await LocationService.getCurrentLocation();
    
    if (position != null) {
      setState(() {
        _currentLocation = LatLng(position.latitude, position.longitude);
      });
      _mapController.move(_currentLocation!, 13);
    }
    
    await _loadRestaurants();
  }

  Future<void> _loadRestaurants() async {
    final response = await supabase.from('restaurants').select();
    final allRestaurants = List<Map<String, dynamic>>.from(response);
    
    setState(() {
      _restaurants = allRestaurants;
      _isLoading = false;
    });
    
    _calculateNearbyRestaurants();
  }

  void _calculateNearbyRestaurants() {
    if (_currentLocation == null) return;
    
    final nearby = _restaurants.where((restaurant) {
      final lat = restaurant['latitude'] as double?;
      final lng = restaurant['longitude'] as double?;
      if (lat == null || lng == null) return false;
      
      final distance = AIRouteOptimization.calculateDistance(
        _currentLocation!,
        LatLng(lat, lng),
      );
      return distance <= 5; // 5 كم
    }).toList();
    
    setState(() {
      _nearbyRestaurants = nearby;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('مطاعم قريبة منك'),
        backgroundColor: Colors.deepOrange,
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: () {
              if (_currentLocation != null) {
                _mapController.move(_currentLocation!, 13);
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // الخريطة
          Expanded(
            flex: 2,
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _currentLocation ?? const LatLng(18.0837, -15.9729),
                initialZoom: 12,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.wassel.app',
                ),
                MarkerLayer(
                  markers: [
                    if (_currentLocation != null)
                      Marker(
                        width: 40,
                        height: 40,
                        point: _currentLocation!,
                        child: const Icon(
                          Icons.my_location,
                          color: Colors.blue,
                          size: 40,
                        ),
                      ),
                    ..._restaurants.map((restaurant) {
                      final lat = restaurant['latitude'] as double?;
                      final lng = restaurant['longitude'] as double?;
                      if (lat == null || lng == null) return null;
                      
                      final isNearby = _nearbyRestaurants.contains(restaurant);
                      
                      return Marker(
                        width: 60,
                        height: 60,
                        point: LatLng(lat, lng),
                        child: GestureDetector(
                          onTap: () {
                            _showRestaurantDetails(restaurant);
                          },
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: isNearby ? Colors.deepOrange : Colors.grey,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.2),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.restaurant,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              Container(
                                margin: const EdgeInsets.only(top: 2),
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.2),
                                      blurRadius: 2,
                                    ),
                                  ],
                                ),
                                child: Text(
                                  restaurant['name']?.toString() ?? '',
                                  style: const TextStyle(fontSize: 10),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).whereType<Marker>().toList(),
                  ],
                ),
              ],
            ),
          ),
          // قائمة المطاعم القريبة
          Container(
            height: 120,
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: Text(
                    'مطاعم قريبة منك',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _nearbyRestaurants.length,
                    itemBuilder: (context, index) {
                      final restaurant = _nearbyRestaurants[index];
                      return GestureDetector(
                        onTap: () => _showRestaurantDetails(restaurant),
                        child: Container(
                          width: 150,
                          margin: const EdgeInsets.all(8),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                restaurant['name'] ?? '',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                restaurant['category'] ?? 'مطعم',
                                style: const TextStyle(fontSize: 12),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const Spacer(),
                              Text(
                                '📍 ${_getDistance(restaurant)}',
                                style: const TextStyle(fontSize: 10, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getDistance(Map<String, dynamic> restaurant) {
    if (_currentLocation == null) return 'غير محدد';
    
    final lat = restaurant['latitude'] as double?;
    final lng = restaurant['longitude'] as double?;
    if (lat == null || lng == null) return 'غير محدد';
    
    final distance = AIRouteOptimization.calculateDistance(
      _currentLocation!,
      LatLng(lat, lng),
    );
    
    if (distance < 1) {
      return '${(distance * 1000).toInt()} متر';
    }
    return '${distance.toStringAsFixed(1)} كم';
  }

  void _showRestaurantDetails(Map<String, dynamic> restaurant) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              restaurant['name'] ?? '',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(restaurant['category'] ?? 'مطعم'),
            const SizedBox(height: 8),
            Text(restaurant['address'] ?? 'عنوان غير محدد'),
            const SizedBox(height: 8),
            Text('📍 ${_getDistance(restaurant)}'),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 45,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MenuPage(
                        restaurantId: restaurant['id'],
                        restaurantName: restaurant['name'],
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('عرض القائمة'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}