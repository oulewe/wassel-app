// lib/models/cart_item.dart
import 'package:flutter/material.dart';

class CartItem {
  final String id;
  final String name;  // ✅ اسم المنتج
  final double price; // ✅ سعر المنتج
  int quantity;
  final String? imageUrl; // ✅ رابط الصورة
  final String? menuItemId; // ✅ معرف المنتج الأصلي

  CartItem({
    required this.id,
    required this.name,
    required this.price,
    this.quantity = 1,
    this.imageUrl,
    this.menuItemId,
  });

  double get totalPrice => price * quantity;
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'menu_item_id': menuItemId ?? id,
      'name': name,
      'price': price,
      'quantity': quantity,
      'total': totalPrice,
      'image_url': imageUrl,
    };
  }

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      quantity: json['quantity'] as int? ?? 1,
      imageUrl: json['image_url']?.toString(),
      menuItemId: json['menu_item_id']?.toString(),
    );
  }

  CartItem copyWith({
    String? id,
    String? name,
    double? price,
    int? quantity,
    String? imageUrl,
    String? menuItemId,
  }) {
    return CartItem(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      imageUrl: imageUrl ?? this.imageUrl,
      menuItemId: menuItemId ?? this.menuItemId,
    );
  }

  // ✅ دالة لإنشاء CartItem من بيانات المنتج من قاعدة البيانات
  factory CartItem.fromMenuItem(Map<String, dynamic> menuItem, {String? id}) {
    return CartItem(
      id: id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: menuItem['name']?.toString() ?? '',
      price: (menuItem['price'] as num?)?.toDouble() ?? 0.0,
      quantity: 1,
      imageUrl: menuItem['image_url']?.toString(),
      menuItemId: menuItem['id']?.toString(),
    );
  }

  @override
  String toString() {
    return 'CartItem(id: $id, name: $name, price: $price, quantity: $quantity)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CartItem && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}