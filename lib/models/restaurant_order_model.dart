import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

class RestaurantOrderModel {
  final String id;
  final String userId;
  final double totalPrice;
  String status;
  final String paymentMethod;
  final String? paymentStatus;
  final String address;
  final String phone;
  final DateTime createdAt;
  final String? userName;
  final List<dynamic> items;
  final DateTime? scheduledTime;
  final int? itemsCount;
  final int? sequentialNumber;

  RestaurantOrderModel({
    required this.id,
    required this.userId,
    required this.totalPrice,
    required this.status,
    required this.paymentMethod,
    this.paymentStatus,
    required this.address,
    required this.phone,
    required this.createdAt,
    this.userName,
    this.items = const [],
    this.scheduledTime,
    this.itemsCount,
    this.sequentialNumber,
  });

  factory RestaurantOrderModel.fromJson(Map<String, dynamic> json) {
    return RestaurantOrderModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      totalPrice: (json['total_price'] as num?)?.toDouble() ?? 0.0,
      status: json['status']?.toString() ?? 'pending',
      paymentMethod: json['payment_method']?.toString() ?? 'cash',
      paymentStatus: json['payment_status']?.toString(),
      address: json['address']?.toString() ?? '',
      phone: json['phone_number']?.toString() ?? json['phone']?.toString() ?? '',
      createdAt: json['created_at'] != null 
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      userName: json['restaurants'] != null 
          ? json['restaurants']['name']?.toString() 
          : null,
      items: json['items'] ?? [],
      scheduledTime: json['scheduled_time'] != null 
          ? DateTime.tryParse(json['scheduled_time'].toString()) 
          : null,
      itemsCount: json['items_count'] as int?,
      sequentialNumber: json['sequential_number'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'total_price': totalPrice,
      'status': status,
      'payment_method': paymentMethod,
      'payment_status': paymentStatus,
      'address': address,
      'phone_number': phone,
      'created_at': createdAt.toIso8601String(),
      'restaurants': userName != null ? {'name': userName} : null,
      'items': items,
      'scheduled_time': scheduledTime?.toIso8601String(),
      'items_count': itemsCount,
      'sequential_number': sequentialNumber,
    };
  }

  // ✅ دالة مترجمة للحالة
  String getStatusText() {
    switch (status.toLowerCase()) {
      case 'pending': return 'pending'.tr();
      case 'preparing': return 'preparing'.tr();
      case 'ready': return 'ready'.tr();
      case 'delivering': return 'delivering'.tr();
      case 'delivered': return 'delivered'.tr();
      case 'cancelled': return 'cancelled'.tr();
      default: return status;
    }
  }

  // ✅ لون الحالة
  Color getStatusColor() {
    switch (status.toLowerCase()) {
      case 'pending': return Colors.orange;
      case 'preparing': return Colors.blue;
      case 'ready': return Colors.green;
      case 'delivering': return Colors.purple;
      case 'delivered': return Colors.teal;
      case 'cancelled': return Colors.red;
      default: return Colors.grey;
    }
  }

  // ✅ دالة مترجمة لطريقة الدفع
  String getPaymentMethodText() {
    switch (paymentMethod.toLowerCase()) {
      case 'cash': return 'cash'.tr();
      case 'card': return 'card'.tr();
      default: return paymentMethod;
    }
  }

  // ✅ دالة للحصول على نص حالة الدفع
  String getPaymentStatusText() {
    switch (paymentStatus?.toLowerCase()) {
      case 'completed':
        return 'مدفوع';
      case 'pending':
        return 'قيد الانتظار';
      case 'failed':
        return 'فشل الدفع';
      default:
        return 'غير محدد';
    }
  }

  // ✅ لون حالة الدفع
  Color getPaymentStatusColor() {
    switch (paymentStatus?.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'failed':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // ✅ عدد العناصر (من items أو itemsCount)
  int get itemCount {
    if (itemsCount != null) return itemsCount!;
    return items.length;
  }
  
  // ✅ الكمية الإجمالية
  int get totalQuantity {
    int total = 0;
    for (var item in items) {
      total += (item['quantity'] as int?) ?? 0;
    }
    return total;
  }

  // ✅ رقم الطلب المنسق (قصير ومنتظم)
  String getFormattedOrderNumber() {
    final num = sequentialNumber ?? _extractSequentialNumber(id);
    return '#${num.toString().padLeft(4, '0')}';
  }

  // ✅ رقم الطلب المختصر (للخلفية)
  String getShortId() {
    return id.length > 8 ? id.substring(0, 8) : id;
  }

  // ✅ استخراج رقم تسلسلي من الـ UUID (تم الإصلاح)
  int _extractSequentialNumber(String id) {
    if (id.length >= 8) {
      final parsed = int.tryParse(id.substring(0, 8), radix: 16);
      if (parsed != null) {
        return parsed.abs() % 10000;
      }
    }
    return id.hashCode.abs() % 10000;
  }

  // ✅ نص ملخص الطلب
  String getSummaryText() {
    return '${'order_id'.tr()}: ${getFormattedOrderNumber()}\n'
        '${'total_price'.tr()}: ${totalPrice.toStringAsFixed(2)} MRU\n'
        '${'items'.tr()}: $itemCount\n'
        '${'status'.tr()}: ${getStatusText()}\n'
        'حالة الدفع: ${getPaymentStatusText()}';
  }

  // ✅ رقم الطلب مع الترجمة
  String getFormattedOrderId() {
    return '${'order_id'.tr()} ${getFormattedOrderNumber()}';
  }

  // ✅ السعر مع الترجمة
  String getFormattedPrice() {
    return '${'total_price'.tr()}: ${totalPrice.toStringAsFixed(2)} MRU';
  }

  // ✅ التحقق من صحة الطلب
  bool get isValid {
    return id.isNotEmpty && userId.isNotEmpty && totalPrice > 0;
  }

  // ✅ نسخة معدلة من الطلب
  RestaurantOrderModel copyWith({
    String? id,
    String? userId,
    double? totalPrice,
    String? status,
    String? paymentMethod,
    String? paymentStatus,
    String? address,
    String? phone,
    DateTime? createdAt,
    String? userName,
    List<dynamic>? items,
    DateTime? scheduledTime,
    int? itemsCount,
    int? sequentialNumber,
  }) {
    return RestaurantOrderModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      totalPrice: totalPrice ?? this.totalPrice,
      status: status ?? this.status,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      createdAt: createdAt ?? this.createdAt,
      userName: userName ?? this.userName,
      items: items ?? this.items,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      itemsCount: itemsCount ?? this.itemsCount,
      sequentialNumber: sequentialNumber ?? this.sequentialNumber,
    );
  }

  @override
  String toString() {
    return 'RestaurantOrderModel(id: $id, sequentialNumber: $sequentialNumber, status: $status, paymentStatus: $paymentStatus, total: $totalPrice, items: $itemCount)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RestaurantOrderModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}