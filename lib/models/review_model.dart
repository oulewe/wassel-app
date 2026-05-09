class ReviewModel {
  final String id;
  final String userId;
  final String? restaurantId;
  final String? driverId;
  final double rating;
  final String? comment;
  final DateTime createdAt;
  final String? userName;

  ReviewModel({
    required this.id,
    required this.userId,
    this.restaurantId,
    this.driverId,
    required this.rating,
    this.comment,
    required this.createdAt,
    this.userName,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    return ReviewModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      restaurantId: json['restaurant_id']?.toString(),
      driverId: json['driver_id']?.toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      comment: json['comment']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      userName: json['profiles']?['name']?.toString(),
    );
  }
}