class AppNotification {
  final String id;
  final String userId;
  final String title;
  final String message;
  final String type; // e.g., 'system', 'prestation', 'marketplace'
  final bool isRead;
  final DateTime createdAt;

  AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.type,
    this.isRead = false,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final createdRaw = json['createdAt'] ?? json['created_at'] ?? json['createdat'];
    final rawUser = json['user'] ?? json['user_id'] ?? json['userId'];
    final userId = rawUser is Map ? (rawUser['_id'] ?? rawUser['id'] ?? '').toString() : (rawUser ?? '').toString();
    
    return AppNotification(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      userId: userId,
      title: json['title'] as String? ?? 'Notification',
      message: json['message'] as String? ?? '',
      type: json['type'] as String? ?? 'other',
      isRead: json['isRead'] as bool? ?? json['is_read'] as bool? ?? json['isread'] as bool? ?? false,
      createdAt: createdRaw != null
          ? (DateTime.tryParse(createdRaw.toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'message': message,
      'type': type,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
