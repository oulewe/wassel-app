import 'package:flutter/material.dart';

class OrderModel {
  final String id;
  final String userId;
  final String restaurantId;
  final List<dynamic> items;
  final double totalPrice;
  String status;
  final String? paymentMethod;
  final String address;
  final String? phone;
  final DateTime createdAt;
  final String? userName;
  final String? restaurantName;
  final DateTime? scheduledTime; // ✅ أضف هذا

  OrderModel({
    required this.id,
    required this.userId,
    required this.restaurantId,
    required this.items,
    required this.totalPrice,
    required this.status,
    this.paymentMethod,
    required this.address,
    this.phone,
    required this.createdAt,
    this.userName,
    this.restaurantName,
    this.scheduledTime, // ✅ أضف هذا
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: json['id'].toString(),
      userId: json['user_id']?.toString() ?? '',
      restaurantId: json['restaurant_id']?.toString() ?? '',
      items: json['items'] ?? [],
      totalPrice: (json['total_price'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] ?? 'pending',
      paymentMethod: json['payment_method'],
      address: json['address'] ?? '',
      phone: json['phone'],
      createdAt: DateTime.parse(json['created_at'] ?? DateTime.now().toIso8601String()),
      userName: json['user_name'],
      restaurantName: json['restaurant_name'],
      scheduledTime: json['scheduled_time'] != null ? DateTime.parse(json['scheduled_time']) : null, // ✅ أضف هذا
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'restaurant_id': restaurantId,
      'items': items,
      'total_price': totalPrice,
      'status': status,
      'payment_method': paymentMethod,
      'address': address,
      'phone': phone,
      'created_at': createdAt.toIso8601String(),
      'user_name': userName,
      'restaurant_name': restaurantName,
      if (scheduledTime != null) 'scheduled_time': scheduledTime!.toIso8601String(), // ✅ أضف هذا
    };
  }

  String getStatusText() {
    switch (status) {
      case 'pending': return 'طلب قيد الانتظار';
      case 'preparing': return 'جاري التحضير';
      case 'ready': return 'جاهز للتوصيل';
      case 'delivering': return 'قيد التوصيل';
      case 'delivered': return 'تم التوصيل';
      case 'cancelled': return 'ملغي';
      default: return status;
    }
  }

  IconData getStatusIcon() {
    switch (status) {
      case 'pending': return Icons.pending;
      case 'preparing': return Icons.kitchen;
      case 'ready': return Icons.check_circle_outline;
      case 'delivering': return Icons.delivery_dining;
      case 'delivered': return Icons.check_circle;
      case 'cancelled': return Icons.cancel;
      default: return Icons.pending;
    }
  }

  Color getStatusColor() {
    switch (status) {
      case 'pending': return Colors.orange;
      case 'preparing': return Colors.blue;
      case 'ready': return Colors.green;
      case 'delivering': return Colors.purple;
      case 'delivered': return Colors.green;
      case 'cancelled': return Colors.red;
      default: return Colors.grey;
    }
  }
}

class OrderItemModel {
  final String id;
  final String menuItemId;
  final String name;
  final int quantity;
  final double price;

  OrderItemModel({
    required this.id,
    required this.menuItemId,
    required this.name,
    required this.quantity,
    required this.price,
  });

  double get total => price * quantity;

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      id: json['id'].toString(),
      menuItemId: json['menu_item_id'].toString(),
      name: json['menu_items']?['name'] ?? json['name'] ?? 'Item',
      quantity: json['quantity'] ?? 0,
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'menu_item_id': menuItemId,
      'name': name,
      'quantity': quantity,
      'price': price,
    };
  }
}
