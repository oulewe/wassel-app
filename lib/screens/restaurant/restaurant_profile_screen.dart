import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../providers/cart_provider.dart';
import '../../providers/menu_provider.dart';
import '../../models/menu_item_model.dart';
import '../customer/create_group_order_screen.dart';
import '../../utils/currency_utils.dart';

class RestaurantProfileScreen extends StatefulWidget {
  final String restaurantId;
  final String restaurantName;
  
  const RestaurantProfileScreen({
    super.key,
    required this.restaurantId,
    required this.restaurantName,
  });

  @override
  State<RestaurantProfileScreen> createState() => _RestaurantProfileScreenState();
}

class _RestaurantProfileScreenState extends State<RestaurantProfileScreen> {
  bool _isLoading = true;
  List<MenuItemModel> _menuItems = [];
  String? _restaurantImage;

  @override
  void initState() {
    super.initState();
    _loadMenuItems();
    _loadRestaurantInfo();
  }

  Future<void> _loadMenuItems() async {
    final supabase = Supabase.instance.client;
    
    try {
      final response = await supabase
          .from('menu_items')
          .select()
          .eq('restaurant_id', widget.restaurantId)
          .eq('is_available', true);
      
      setState(() {
        _menuItems = response.map((json) => MenuItemModel.fromJson(json)).toList();
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading menu: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadRestaurantInfo() async {
    final supabase = Supabase.instance.client;
    
    try {
      final response = await supabase
          .from('restaurants')
          .select('image_url')
          .eq('id', widget.restaurantId)
          .maybeSingle();
      
      if (response != null) {
        setState(() {
          _restaurantImage = response['image_url'];
        });
      }
    } catch (e) {
      print('Error loading restaurant info: $e');
    }
  }

  void _addToCart(MenuItemModel item) {
    final cartProvider = context.read<CartProvider>();
    
    cartProvider.addItem(
      {
        'id': item.id,
        'name': item.name,
        'price': item.price,
        'description': item.description,
        'image_url': item.imageUrl,
      },
      widget.restaurantId,
    );
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم إضافة ${item.name} إلى السلة'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.restaurantName),
        backgroundColor: Colors.deepOrange,
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart),
                onPressed: () {
                  Navigator.pushNamed(context, '/cart');
                },
              ),
              Consumer<CartProvider>(
                builder: (context, cart, child) {
                  if (cart.itemCount > 0) {
                    return Positioned(
                      right: 4,
                      top: 4,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          '${cart.itemCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (_restaurantImage != null)
                  Container(
                    height: 150,
                    width: double.infinity,
                    child: CachedNetworkImage(
                      imageUrl: _restaurantImage!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(color: Colors.grey[200]),
                      errorWidget: (_, __, ___) => Container(
                        color: Colors.deepOrange.shade100,
                        child: const Icon(Icons.restaurant, size: 50),
                      ),
                    ),
                  ),
                
                Container(
                  padding: const EdgeInsets.all(16),
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CreateGroupOrderScreen(
                            restaurantId: widget.restaurantId,
                            restaurantName: widget.restaurantName,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.group),
                    label: const Text('طلب جماعي'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepOrange,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                
                Expanded(
                  child: _menuItems.isEmpty
                      ? const Center(child: Text('لا توجد وجبات حالياً'))
                      : ListView.builder(
                          itemCount: _menuItems.length,
                          padding: const EdgeInsets.all(16),
                          itemBuilder: (context, index) {
                            final item = _menuItems[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: const BorderRadius.only(
                                      topLeft: Radius.circular(12),
                                      bottomLeft: Radius.circular(12),
                                    ),
                                    child: CachedNetworkImage(
                                      imageUrl: item.imageUrl ?? '',
                                      width: 80,
                                      height: 80,
                                      fit: BoxFit.cover,
                                      placeholder: (_, __) => Container(
                                        width: 80,
                                        height: 80,
                                        color: Colors.grey[200],
                                        child: const Icon(Icons.fastfood),
                                      ),
                                      errorWidget: (_, __, ___) => Container(
                                        width: 80,
                                        height: 80,
                                        color: Colors.grey[200],
                                        child: const Icon(Icons.fastfood),
                                      ),
                                    ),
                                  ),
                                  
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          ),
                                          if (item.description != null)
                                            Text(
                                              item.description!,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey[600],
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          const SizedBox(height: 8),
                                          Text(
                                            CurrencyUtils.format(item.price),
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: Colors.deepOrange,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  
                                  IconButton(
                                    icon: const Icon(Icons.add_shopping_cart),
                                    color: Colors.deepOrange,
                                    onPressed: () => _addToCart(item),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}