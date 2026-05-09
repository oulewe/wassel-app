import 'package:flutter/material.dart';
import '../models/cart_item.dart';

class CartProvider extends ChangeNotifier {
  List<CartItem> _items = [];
  String? _restaurantId;
  String? _restaurantName;

  List<CartItem> get items => _items;
  String? get restaurantId => _restaurantId;
  String? get restaurantName => _restaurantName;
  
  int get itemCount => _items.length;
  
  double get totalAmount {
    return _items.fold(0, (sum, item) => sum + item.totalPrice);
  }

  void addItem(Map<String, dynamic> menuItem, String restaurantId, {String? restaurantName}) {
    // التحقق من نفس المطعم
    if (_restaurantId != null && _restaurantId != restaurantId) {
      clearCart();
    }
    
    // تعيين معرف المطعم إذا كانت السلة فارغة
    if (_items.isEmpty) {
      _restaurantId = restaurantId;
      _restaurantName = restaurantName;
    }
    
    final existingIndex = _items.indexWhere(
      (item) => item.menuItemId == menuItem['id'].toString()
    );

    if (existingIndex >= 0) {
      _items[existingIndex].quantity++;
    } else {
      _items.add(CartItem.fromMenuItem(menuItem));
    }
    notifyListeners();
  }

  void removeItem(int index) {
    _items.removeAt(index);
    if (_items.isEmpty) {
      _restaurantId = null;
      _restaurantName = null;
    }
    notifyListeners();
  }
  
  void removeItemById(String itemId) {
    _items.removeWhere((item) => item.id == itemId);
    if (_items.isEmpty) {
      _restaurantId = null;
      _restaurantName = null;
    }
    notifyListeners();
  }

  void updateQuantity(int index, int quantity) {
    if (quantity <= 0) {
      _items.removeAt(index);
      if (_items.isEmpty) {
        _restaurantId = null;
        _restaurantName = null;
      }
    } else {
      _items[index].quantity = quantity;
    }
    notifyListeners();
  }
  
  void updateQuantityById(String itemId, int quantity) {
    final index = _items.indexWhere((item) => item.id == itemId);
    if (index >= 0) {
      if (quantity <= 0) {
        _items.removeAt(index);
        if (_items.isEmpty) {
          _restaurantId = null;
          _restaurantName = null;
        }
      } else {
        _items[index].quantity = quantity;
      }
      notifyListeners();
    }
  }

  void clearCart() {
    _items.clear();
    _restaurantId = null;
    _restaurantName = null;
    notifyListeners();
  }
  
  // دالة للحصول على عدد العناصر في السلة
  int getTotalQuantity() {
    return _items.fold(0, (sum, item) => sum + item.quantity);
  }

  // ✅ دالة مساعدة لتحضير بيانات الطلب من السلة
  Map<String, dynamic> prepareOrderData({
    required String userId,
    required String address,
    required String phoneNumber,
    String? notes,
  }) {
    if (_items.isEmpty) {
      throw Exception('السلة فارغة');
    }
    
    if (_restaurantId == null || _restaurantId!.isEmpty) {
      throw Exception('معرف المطعم غير موجود');
    }
    
    return {
      'user_id': userId,
      'restaurant_id': _restaurantId,
      'items': _items.map((item) => {
        'id': item.menuItemId ?? item.id,
        'name': item.name,
        'price': item.price,
        'quantity': item.quantity,
        'total': item.totalPrice,
      }).toList(),
      'total_price': totalAmount,
      'status': 'pending',
      'address': address,
      'phone_number': phoneNumber,
      'notes': notes ?? '',
      'payment_method': 'cash',
      'delivery_fee': 2.00,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  // ✅ دالة للتحقق من صحة السلة قبل الطلب
  bool isValidOrder() {
    return _items.isNotEmpty && _restaurantId != null && _restaurantId!.isNotEmpty;
  }

  // ✅ دالة للحصول على ملخص الطلب
  Map<String, dynamic> getOrderSummary() {
    return {
      'restaurantId': _restaurantId,
      'restaurantName': _restaurantName,
      'itemCount': itemCount,
      'totalQuantity': getTotalQuantity(),
      'subtotal': totalAmount,
      'deliveryFee': 2.00,
      'total': totalAmount + 2.00,
      'items': _items.map((item) => {
        'id': item.id,
        'name': item.name,
        'quantity': item.quantity,
        'price': item.price,
        'total': item.totalPrice,
        'imageUrl': item.imageUrl,
      }).toList(),
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'items': _items.map((item) => item.toJson()).toList(),
      'restaurant_id': _restaurantId,
      'restaurant_name': _restaurantName,
    };
  }

  void loadFromJson(Map<String, dynamic> json) {
    _items = (json['items'] as List?)?.map((e) => CartItem.fromJson(e)).toList() ?? [];
    _restaurantId = json['restaurant_id'];
    _restaurantName = json['restaurant_name'];
    notifyListeners();
  }
}