import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

class RestaurantModel {
  final String id;
  final String name;
  final String? phone;
  final String? location;
  final String? category;
  final bool isOpen;
  final double? rating;
  final String? imageUrl;
  final DateTime createdAt;
  final String? userId;
  
  // حقول إضافية
  final String? address;
  final String? description;
  final int? deliveryTime;
  final double? deliveryFee;
  final double? minOrderAmount;
  final List<String>? workingHours;
  final List<String>? images;

  RestaurantModel({
    required this.id,
    required this.name,
    this.phone,
    this.location,
    this.category,
    required this.isOpen,
    this.rating,
    this.imageUrl,
    required this.createdAt,
    this.userId,
    this.address,
    this.description,
    this.deliveryTime,
    this.deliveryFee,
    this.minOrderAmount,
    this.workingHours,
    this.images,
  });

  factory RestaurantModel.fromJson(Map<String, dynamic> json) {
    return RestaurantModel(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      phone: json['phone'],
      location: json['location'],
      category: json['category'],
      isOpen: json['is_open'] ?? true,
      rating: json['rating']?.toDouble(),
      imageUrl: json['image_url'],
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) 
          : DateTime.now(),
      userId: json['user_id'],
      address: json['address'],
      description: json['description'],
      deliveryTime: json['delivery_time'],
      deliveryFee: json['delivery_fee']?.toDouble(),
      minOrderAmount: json['min_order_amount']?.toDouble(),
      workingHours: json['working_hours'] != null 
          ? List<String>.from(json['working_hours']) 
          : null,
      images: json['images'] != null 
          ? List<String>.from(json['images']) 
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'location': location,
      'category': category,
      'is_open': isOpen,
      'rating': rating,
      'image_url': imageUrl,
      'created_at': createdAt.toIso8601String(),
      'user_id': userId,
      'address': address,
      'description': description,
      'delivery_time': deliveryTime,
      'delivery_fee': deliveryFee,
      'min_order_amount': minOrderAmount,
      'working_hours': workingHours,
      'images': images,
    };
  }

  // الحصول على نص حالة المطعم (مفتوح/مغلق)
  String getStatusText() {
    return isOpen ? 'open'.tr() : 'closed'.tr();
  }

  // الحصول على لون حالة المطعم
  Color getStatusColor() {
    return isOpen ? Colors.green : Colors.red;
  }

  // الحصول على نص التصنيف
  String getCategoryText() {
    switch (category?.toLowerCase()) {
      case 'fast_food':
        return 'fast_food'.tr();
      case 'cafe':
        return 'cafe'.tr();
      case 'restaurant':
        return 'restaurant'.tr();
      case 'bakery':
        return 'bakery'.tr();
      default:
        return category ?? 'restaurant'.tr();
    }
  }

  // الحصول على نص التقييم منسق
  String getFormattedRating() {
    if (rating == null) return 'no_ratings'.tr();
    return rating!.toStringAsFixed(1);
  }

  // الحصول على نص وقت التوصيل
  String getDeliveryTimeText() {
    if (deliveryTime == null) return 'unknown'.tr();
    return '${deliveryTime} ${'minutes'.tr()}';
  }

  // الحصول على نص رسوم التوصيل
  String getDeliveryFeeText() {
    if (deliveryFee == null) return 'free_delivery'.tr();
    if (deliveryFee == 0) return 'free_delivery'.tr();
    return '${deliveryFee!.toStringAsFixed(0)} MRU';
  }

  // الحصول على نص الحد الأدنى للطلب
  String getMinOrderText() {
    if (minOrderAmount == null) return 'no_minimum'.tr();
    return '${minOrderAmount!.toStringAsFixed(0)} MRU';
  }

  // نسخة من الكائن مع تحديث بعض الحقول
  RestaurantModel copyWith({
    String? id,
    String? name,
    String? phone,
    String? location,
    String? category,
    bool? isOpen,
    double? rating,
    String? imageUrl,
    DateTime? createdAt,
    String? userId,
    String? address,
    String? description,
    int? deliveryTime,
    double? deliveryFee,
    double? minOrderAmount,
    List<String>? workingHours,
    List<String>? images,
  }) {
    return RestaurantModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      location: location ?? this.location,
      category: category ?? this.category,
      isOpen: isOpen ?? this.isOpen,
      rating: rating ?? this.rating,
      imageUrl: imageUrl ?? this.imageUrl,
      createdAt: createdAt ?? this.createdAt,
      userId: userId ?? this.userId,
      address: address ?? this.address,
      description: description ?? this.description,
      deliveryTime: deliveryTime ?? this.deliveryTime,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      minOrderAmount: minOrderAmount ?? this.minOrderAmount,
      workingHours: workingHours ?? this.workingHours,
      images: images ?? this.images,
    );
  }

  // التحقق من صحة بيانات المطعم
  bool get isValid {
    return id.isNotEmpty && name.isNotEmpty;
  }

  // الحصول على عنوان مختصر
  String getShortAddress() {
    if (address == null) return location ?? '';
    if (address!.length <= 30) return address!;
    return '${address!.substring(0, 27)}...';
  }

  @override
  String toString() {
    return 'RestaurantModel(id: $id, name: $name, isOpen: $isOpen, rating: $rating)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RestaurantModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}