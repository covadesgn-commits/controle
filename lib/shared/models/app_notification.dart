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
    final createdRaw = json['createdat'] ?? json['created_at'] ?? json['createdAt'];
    return AppNotification(
      id: json['id'].toString(),
      userId: json['user_id'] as String,
      title: json['title'] as String,
      message: json['message'] as String,
      type: json['type'] as String,
      isRead: json['isread'] as bool? ?? json['is_read'] as bool? ?? false,
      createdAt: createdRaw != null
          ? DateTime.tryParse(createdRaw as String) ?? DateTime.now()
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
