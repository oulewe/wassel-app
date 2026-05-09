import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

class TakeawayOrderModel {
  final String id;
  final String restaurantId;
  final String? customerName;
  final String? customerPhone;
  final List<TakeawayItem> items;
  final double totalPrice;
  final String paymentMethod;
  final DateTime createdAt;
  final bool isPaid;
  final String? notes;

  TakeawayOrderModel({
    required this.id,
    required this.restaurantId,
    this.customerName,
    this.customerPhone,
    required this.items,
    required this.totalPrice,
    required this.paymentMethod,
    required this.createdAt,
    this.isPaid = true,
    this.notes,
  });

  factory TakeawayOrderModel.fromJson(Map<String, dynamic> json) {
    return TakeawayOrderModel(
      id: json['id']?.toString() ?? '',
      restaurantId: json['restaurant_id']?.toString() ?? '',
      customerName: json['customer_name']?.toString(),
      customerPhone: json['customer_phone']?.toString(),
      items: (json['items'] as List?)
              ?.map((e) => TakeawayItem.fromJson(e))
              .toList() ??
          [],
      totalPrice: (json['total_price'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: json['payment_method']?.toString() ?? 'cash',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      isPaid: json['is_paid'] ?? true,
      notes: json['notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'restaurant_id': restaurantId,
      'customer_name': customerName,
      'customer_phone': customerPhone,
      'items': items.map((e) => e.toJson()).toList(),
      'total_price': totalPrice,
      'payment_method': paymentMethod,
      'created_at': createdAt.toIso8601String(),
      'is_paid': isPaid,
      'notes': notes,
    };
  }

  // ✅ رقم الطلب المنسق (منتظم) - استخراج آخر 8 أرقام
  String getFormattedId() {
    if (id.isEmpty) return 'جاري الإنشاء...';
    final shortId = id.length > 8 ? id.substring(id.length - 8) : id;
    return '#${shortId.toUpperCase()}';
  }

  // ✅ السعر المنسق
  String getFormattedPrice() {
    return '${totalPrice.toStringAsFixed(2)} MRU';
  }

  String getPaymentMethodText() {
    switch (paymentMethod.toLowerCase()) {
      case 'cash':
        return 'cash'.tr();
      case 'card':
        return 'card'.tr();
      case 'moosyl':
        return 'Moosyl';
      default:
        return paymentMethod;
    }
  }

  IconData getPaymentMethodIcon() {
    switch (paymentMethod.toLowerCase()) {
      case 'cash':
        return Icons.money;
      case 'card':
        return Icons.credit_card;
      case 'moosyl':
        return Icons.phone_android;
      default:
        return Icons.payment;
    }
  }

  // ✅ اسم طريقة الدفع للعرض (دعم جميع المحافظ)
  String getPaymentMethodDisplayName() {
    switch (paymentMethod.toLowerCase()) {
      case 'cash':
        return 'دفع نقدي';
      case 'cash_takeaway':
        return 'دفع نقدي (في المطعم)';
      case 'bankily':
        return 'Bankily';
      case 'masrivi':
        return 'Masrivi';
      case 'sedad':
        return 'Sedad';
      case 'moov':
        return 'Moov Money';
      case 'moosyl':
        return 'Moosyl';
      default:
        return paymentMethod;
    }
  }

  int get itemCount => items.length;
  int get totalQuantity => items.fold(0, (sum, item) => sum + item.quantity);
}

class TakeawayItem {
  final String id;
  final String name;
  final int quantity;
  final double price;
  final String? notes;

  TakeawayItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.price,
    this.notes,
  });

  factory TakeawayItem.fromJson(Map<String, dynamic> json) {
    return TakeawayItem(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      notes: json['notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'quantity': quantity,
      'price': price,
      'notes': notes,
    };
  }

  double get total => price * quantity;
}