class Coupon {
  final String id;
  final String code;
  final String? description;
  final String discountType;
  final double discountValue;
  final double minOrderValue;
  final double? maxDiscount;
  final int usageLimit;
  final int usedCount;
  final DateTime startDate;
  final DateTime? endDate;
  final bool isActive;

  Coupon({
    required this.id,
    required this.code,
    this.description,
    required this.discountType,
    required this.discountValue,
    required this.minOrderValue,
    this.maxDiscount,
    required this.usageLimit,
    required this.usedCount,
    required this.startDate,
    this.endDate,
    required this.isActive,
  });

  bool get isValid {
    if (!isActive) return false;
    if (endDate != null && DateTime.now().isAfter(endDate!)) return false;
    if (usedCount >= usageLimit) return false;
    return true;
  }

  double calculateDiscount(double orderTotal) {
    if (orderTotal < minOrderValue) return 0;
    
    double discount = 0;
    if (discountType == 'percentage') {
      discount = orderTotal * (discountValue / 100);
      if (maxDiscount != null && discount > maxDiscount!) {
        discount = maxDiscount!;
      }
    } else {
      discount = discountValue;
    }
    return discount > orderTotal ? orderTotal : discount;
  }

  factory Coupon.fromJson(Map<String, dynamic> json) {
    return Coupon(
      id: json['id']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      description: json['description']?.toString(),
      discountType: json['discount_type']?.toString() ?? 'percentage',
      discountValue: (json['discount_value'] as num?)?.toDouble() ?? 0,
      minOrderValue: (json['min_order_value'] as num?)?.toDouble() ?? 0,
      maxDiscount: (json['max_discount'] as num?)?.toDouble(),
      usageLimit: json['usage_limit'] ?? 1,
      usedCount: json['used_count'] ?? 0,
      startDate: DateTime.parse(json['start_date']),
      endDate: json['end_date'] != null ? DateTime.parse(json['end_date']) : null,
      isActive: json['is_active'] ?? true,
    );
  }
}
