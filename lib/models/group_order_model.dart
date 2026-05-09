class GroupOrderSession {
  final String id;
  final String hostUserId;
  final String restaurantId;
  final String sessionCode;
  final String status;
  final DateTime createdAt;
  final DateTime? closedAt;
  final DateTime expiresAt;

  GroupOrderSession({
    required this.id,
    required this.hostUserId,
    required this.restaurantId,
    required this.sessionCode,
    required this.status,
    required this.createdAt,
    this.closedAt,
    required this.expiresAt,
  });

  bool get isActive => status == 'active' && DateTime.now().isBefore(expiresAt);

  factory GroupOrderSession.fromJson(Map<String, dynamic> json) {
    return GroupOrderSession(
      id: json['id']?.toString() ?? '',
      hostUserId: json['host_user_id']?.toString() ?? '',
      restaurantId: json['restaurant_id']?.toString() ?? '',
      sessionCode: json['session_code']?.toString() ?? '',
      status: json['status']?.toString() ?? 'active',
      createdAt: DateTime.parse(json['created_at']),
      closedAt: json['closed_at'] != null ? DateTime.parse(json['closed_at']) : null,
      expiresAt: DateTime.parse(json['expires_at']),
    );
  }
}

class GroupOrderParticipant {
  final String id;
  final String groupOrderId;
  final String userId;
  final String userName;
  final List<dynamic> items;
  final double subtotal;
  final double shareAmount;
  final DateTime joinedAt;
  final bool isReady;

  GroupOrderParticipant({
    required this.id,
    required this.groupOrderId,
    required this.userId,
    required this.userName,
    required this.items,
    required this.subtotal,
    required this.shareAmount,
    required this.joinedAt,
    required this.isReady,
  });

  factory GroupOrderParticipant.fromJson(Map<String, dynamic> json) {
    return GroupOrderParticipant(
      id: json['id']?.toString() ?? '',
      groupOrderId: json['group_order_id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      userName: json['user_name']?.toString() ?? '',
      items: json['items'] ?? [],
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0,
      shareAmount: (json['share_amount'] as num?)?.toDouble() ?? 0,
      joinedAt: DateTime.parse(json['joined_at']),
      isReady: json['is_ready'] ?? false,
    );
  }
}
