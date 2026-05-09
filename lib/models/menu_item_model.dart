import 'package:flutter/material.dart';

class MenuItemModel {
  final String id;
  final String restaurantId;
  final String name;
  final double price;
  final String? description;
  final String? imageUrl;
  final bool isAvailable;

  MenuItemModel({
    required this.id,
    required this.restaurantId,
    required this.name,
    required this.price,
    this.description,
    this.imageUrl,
    required this.isAvailable,
  });

  factory MenuItemModel.fromJson(Map<String, dynamic> json) {
    return MenuItemModel(
      id: json['id']?.toString() ?? '',
      restaurantId: json['restaurant_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      description: json['description']?.toString(),
      imageUrl: json['image_url']?.toString(),
      isAvailable: json['is_available'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      // ✅ فقط أضف id إذا كان موجوداً وغير فارغ
      if (id.isNotEmpty) 'id': id,
      'restaurant_id': restaurantId,
      'name': name,
      'price': price,
      if (description != null) 'description': description,
      if (imageUrl != null) 'image_url': imageUrl,
      'is_available': isAvailable,
    };
  }
  
  // ✅ دالة مساعدة لإنشاء وجبة جديدة بدون ID (للإضافة)
  factory MenuItemModel.forInsert({
    required String restaurantId,
    required String name,
    required double price,
    String? description,
    String? imageUrl,
    bool isAvailable = true,
  }) {
    return MenuItemModel(
      id: '',  // ✅ ID فارغ، سيتم توليده من قاعدة البيانات
      restaurantId: restaurantId,
      name: name,
      price: price,
      description: description,
      imageUrl: imageUrl,
      isAvailable: isAvailable,
    );
  }
  
  // ✅ دالة مساعدة لنسخ الكائن مع تغيير بعض القيم
  MenuItemModel copyWith({
    String? id,
    String? restaurantId,
    String? name,
    double? price,
    String? description,
    String? imageUrl,
    bool? isAvailable,
  }) {
    return MenuItemModel(
      id: id ?? this.id,
      restaurantId: restaurantId ?? this.restaurantId,
      name: name ?? this.name,
      price: price ?? this.price,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      isAvailable: isAvailable ?? this.isAvailable,
    );
  }
}
