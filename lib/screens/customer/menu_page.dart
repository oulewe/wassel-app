import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wassel_app/providers/cart_provider.dart';
import 'package:wassel_app/screens/cart_screen.dart';
import 'package:wassel_app/screens/checkout_screen.dart';
import 'package:wassel_app/utils/currency_utils.dart';

class MenuPage extends StatefulWidget {
  final dynamic restaurantId;
  final String restaurantName;

  const MenuPage({
    super.key,
    required this.restaurantId,
    required this.restaurantName,
  });

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  final supabase = Supabase.instance.client;
  List menuItems = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchMenuItems();
  }

  Future<void> fetchMenuItems() async {
    setState(() => isLoading = true);
    try {
      print('🔍 المعرف المرسل للمطعم: ${widget.restaurantId}');
      final data = await supabase
          .from('menu_items')
          .select()
          .eq('restaurant_id', widget.restaurantId);
      
      print('✅ عدد الوجبات المستلمة: ${data.length}');
      for (var item in data) {
        print('📦 الوجبة: ${item['name']} - السعر: ${item['price']}');
      }
      
      setState(() {
        menuItems = data;
        isLoading = false;
      });
    } catch (e) {
      print('❌ خطأ في جلب الوجبات: $e');
      setState(() => isLoading = false);
    }
  }

  // ✅ دالة addToCart مع زر الدفع الآن
  void _addToCart(Map<String, dynamic> item) {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    cartProvider.addItem(item, widget.restaurantId.toString());
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم إضافة ${item['name']} إلى السلة'),
        action: SnackBarAction(
          label: 'الدفع الآن',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => CheckoutScreen(
                  restaurantId: widget.restaurantId.toString(),
                  restaurantName: widget.restaurantName,
                ),
              ),
            );
          },
        ),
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
          Consumer<CartProvider>(
            builder: (context, cart, child) => Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.shopping_cart),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CartScreen()),
                  ),
                ),
                if (cart.itemCount > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                      child: Text('${cart.itemCount}', style: const TextStyle(color: Colors.white, fontSize: 10)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : menuItems.isEmpty
              ? const Center(child: Text('لا توجد وجبات'))
              : ListView.builder(
                  itemCount: menuItems.length,
                  padding: const EdgeInsets.all(16),
                  itemBuilder: (context, index) {
                    final item = menuItems[index];
                    return Card(
                      child: ListTile(
                        title: Text(item['name'] ?? ''),
                        subtitle: Text(CurrencyUtils.format((item['price'] ?? 0).toDouble())),
                        trailing: IconButton(
                          icon: const Icon(Icons.add_shopping_cart),
                          onPressed: () => _addToCart(item),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}