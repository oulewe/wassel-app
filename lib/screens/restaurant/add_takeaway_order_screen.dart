import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../providers/menu_provider.dart';
import '../../providers/takeaway_provider.dart';
import '../../models/takeaway_order_model.dart';
import '../../models/menu_item_model.dart';
import '../../widgets/payment_method_selector.dart';
import '../../services/print_service.dart';
import '../../screens/payment/payment_screen.dart'; // ✅ أضف هذا

class AddTakeawayOrderScreen extends StatefulWidget {
  final String restaurantId;
  final String restaurantName; // ✅ أضف هذا

  const AddTakeawayOrderScreen({
    super.key,
    required this.restaurantId,
    required this.restaurantName, // ✅ أضف هذا
  });

  @override
  State<AddTakeawayOrderScreen> createState() => _AddTakeawayOrderScreenState();
}

class _AddTakeawayOrderScreenState extends State<AddTakeawayOrderScreen> {
  final _customerNameController = TextEditingController();
  final _customerPhoneController = TextEditingController();
  final _notesController = TextEditingController();
  String _selectedPaymentMethod = 'cash';
  List<CartItem> _cartItems = [];
  bool _isLoading = false;
  bool _isMenuLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMenu();
  }

  @override
  void dispose() {
    _customerNameController.dispose();
    _customerPhoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadMenu() async {
    setState(() => _isMenuLoading = true);
    
    final menuProvider = Provider.of<MenuProvider>(context, listen: false);
    
    await menuProvider.init(widget.restaurantId);
    
    setState(() => _isMenuLoading = false);
  }

  void _addToCart(MenuItemModel menuItem) {
    setState(() {
      final existingIndex = _cartItems.indexWhere((item) => item.id == menuItem.id);
      if (existingIndex != -1) {
        _cartItems[existingIndex].quantity++;
      } else {
        _cartItems.add(CartItem(
          id: menuItem.id,
          name: menuItem.name,
          price: menuItem.price,
          quantity: 1,
        ));
      }
    });
  }

  void _removeFromCart(int index) {
    setState(() {
      if (_cartItems[index].quantity > 1) {
        _cartItems[index].quantity--;
      } else {
        _cartItems.removeAt(index);
      }
    });
  }

  void _clearCart() {
    setState(() {
      _cartItems.clear();
      _customerNameController.clear();
      _customerPhoneController.clear();
      _notesController.clear();
      _selectedPaymentMethod = 'cash';
    });
  }

  double get _totalPrice {
    return _cartItems.fold(0, (sum, item) => sum + (item.price * item.quantity));
  }

  // ✅ دالة إرسال الطلب مع الدفع
  Future<void> _submitOrder() async {
    if (_cartItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('empty_cart'.tr())),
      );
      return;
    }

    setState(() => _isLoading = true);

    final tempOrderId = DateTime.now().millisecondsSinceEpoch.toString();
    
    final orderData = {
      'restaurantId': widget.restaurantId,
      'customerName': _customerNameController.text.isNotEmpty ? _customerNameController.text : null,
      'customerPhone': _customerPhoneController.text.isNotEmpty ? _customerPhoneController.text : null,
      'items': _cartItems.map((item) => ({
        'id': item.id,
        'name': item.name,
        'quantity': item.quantity,
        'price': item.price,
      })).toList(),
      'totalPrice': _totalPrice,
      'paymentMethod': _selectedPaymentMethod,
      'notes': _notesController.text.isNotEmpty ? _notesController.text : null,
    };

    setState(() => _isLoading = false);

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PaymentScreen(
          totalAmountMRU: _totalPrice,
          orderId: tempOrderId,
          restaurantName: widget.restaurantName,
          restaurantId: widget.restaurantId,
          orderData: orderData,
          isTakeaway: true,
        ),
      ),
    );

    if (result == true) {
      await _createTakeawayOrder();
    }
  }

  // ✅ إنشاء طلب الاستلام المباشر بعد الدفع
  Future<void> _createTakeawayOrder() async {
    setState(() => _isLoading = true);

    final order = TakeawayOrderModel(
      id: '',
      restaurantId: widget.restaurantId,
      customerName: _customerNameController.text.isNotEmpty ? _customerNameController.text : null,
      customerPhone: _customerPhoneController.text.isNotEmpty ? _customerPhoneController.text : null,
      items: _cartItems.map((item) => TakeawayItem(
        id: item.id,
        name: item.name,
        quantity: item.quantity,
        price: item.price,
        notes: item.notes,
      )).toList(),
      totalPrice: _totalPrice,
      paymentMethod: _selectedPaymentMethod,
      createdAt: DateTime.now(),
      notes: _notesController.text.isNotEmpty ? _notesController.text : null,
    );

    final success = await Provider.of<TakeawayProvider>(context, listen: false)
        .addTakeawayOrder(order);

    setState(() => _isLoading = false);

    if (success) {
      _clearCart();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('order_placed'.tr()), backgroundColor: Colors.green),
      );
      
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('تم إضافة الطلب'),
          content: const Text('هل تريد طباعة الطلب؟'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('لا'),
            ),
            TextButton(
              onPressed: () async {
                await PrintService.printTakeawayOrderReceipt(order);
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تم إرسال الطلب للطباعة'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                }
              },
              child: const Text('نعم', style: TextStyle(color: Colors.deepOrange)),
            ),
          ],
        ),
      );
      
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('error'.tr()), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('takeaway_order'.tr()),
        backgroundColor: Colors.deepOrange,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return Row(
            children: [
              SizedBox(
                width: constraints.maxWidth * 0.6,
                child: _buildMenuList(),
              ),
              SizedBox(
                width: constraints.maxWidth * 0.4,
                child: _buildCart(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMenuList() {
    final menuProvider = Provider.of<MenuProvider>(context);
    
    if (_isMenuLoading || menuProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (menuProvider.menuItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.restaurant_menu, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            const Text('لا توجد عناصر في القائمة'),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _loadMenu,
              child: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: menuProvider.menuItems.length,
      itemBuilder: (context, index) {
        final item = menuProvider.menuItems[index];
        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: InkWell(
            onTap: () => _addToCart(item),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.fastfood, size: 40, color: Colors.deepOrange),
                  const SizedBox(height: 8),
                  Text(
                    item.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item.price.toStringAsFixed(2)} MRU',
                    style: const TextStyle(color: Colors.deepOrange, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCart() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: const BorderRadius.horizontal(left: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: _customerNameController,
                  decoration: InputDecoration(
                    labelText: 'اسم العميل (اختياري)',
                    prefixIcon: const Icon(Icons.person),
                    border: const OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _customerPhoneController,
                  decoration: InputDecoration(
                    labelText: 'phone'.tr(),
                    prefixIcon: const Icon(Icons.phone),
                    border: const OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  keyboardType: TextInputType.phone,
                ),
              ],
            ),
          ),
          
          Expanded(
            child: _cartItems.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.shopping_cart, size: 64, color: Colors.grey),
                        const SizedBox(height: 16),
                        Text('empty_cart'.tr()),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _cartItems.length,
                    itemBuilder: (context, index) {
                      final item = _cartItems[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: ListTile(
                          title: Text(item.name),
                          subtitle: Text('${item.price.toStringAsFixed(2)} MRU × ${item.quantity}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove, color: Colors.red),
                                onPressed: () => _removeFromCart(index),
                              ),
                              Container(
                                width: 30,
                                alignment: Alignment.center,
                                child: Text(item.quantity.toString()),
                              ),
                              IconButton(
                                icon: const Icon(Icons.add, color: Colors.green),
                                onPressed: () {
                                  final tempItem = MenuItemModel(
                                    id: item.id,
                                    name: item.name,
                                    price: item.price,
                                    restaurantId: widget.restaurantId,
                                    isAvailable: true,
                                  );
                                  _addToCart(tempItem);
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              boxShadow: [BoxShadow(color: Colors.grey.shade300, blurRadius: 4)],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('total'.tr(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    Text(
                      '${_totalPrice.toStringAsFixed(2)} MRU',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.deepOrange),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                PaymentMethodSelector(
                  selectedMethod: _selectedPaymentMethod,
                  onChanged: (method) => setState(() => _selectedPaymentMethod = method),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _notesController,
                  decoration: InputDecoration(
                    labelText: 'notes'.tr(),
                    prefixIcon: const Icon(Icons.note),
                    border: const OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submitOrder,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepOrange,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text('confirm_order'.tr(), style: const TextStyle(fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CartItem {
  final String id;
  final String name;
  final double price;
  int quantity;
  String? notes;

  CartItem({
    required this.id,
    required this.name,
    required this.price,
    this.quantity = 1,
    this.notes,
  });
}