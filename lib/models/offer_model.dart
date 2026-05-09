class OfferModel {
  final String id;
  final String? restaurantId;
  final String title;
  final String description;
  final String discountType;
  final double discountValue;
  final double? minOrderAmount;
  final DateTime startDate;
  final DateTime endDate;
  final bool isActive;
  final String? imageUrl;

  OfferModel({
    required this.id,
    this.restaurantId,
    required this.title,
    required this.description,
    required this.discountType,
    required this.discountValue,
    this.minOrderAmount,
    required this.startDate,
    required this.endDate,
    required this.isActive,
    this.imageUrl,
  });

  factory OfferModel.fromJson(Map<String, dynamic> json) {
    return OfferModel(
      id: json['id']?.toString() ?? '',
      restaurantId: json['restaurant_id']?.toString(),
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      discountType: json['discount_type']?.toString() ?? 'percentage',
      discountValue: (json['discount_value'] as num?)?.toDouble() ?? 0,
      minOrderAmount: (json['min_order_amount'] as num?)?.toDouble(),
      startDate: DateTime.tryParse(json['start_date']?.toString() ?? '') ?? DateTime.now(),
      endDate: DateTime.tryParse(json['end_date']?.toString() ?? '') ?? DateTime.now(),
      isActive: json['is_active'] ?? false,
      imageUrl: json['image_url']?.toString(),
    );
  }

  String getFormattedDiscount() {
    if (discountType == 'percentage') {
      return '${discountValue.toStringAsFixed(0)}%';
    }
    return '${discountValue.toStringAsFixed(2)} MRU';
  }

  bool get isValid {
    final now = DateTime.now();
    return isActive && now.isAfter(startDate) && now.isBefore(endDate);
  }
}