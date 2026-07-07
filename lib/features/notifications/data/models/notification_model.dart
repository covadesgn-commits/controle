/// **NotificationModel**
/// 
/// **Rôle Métier :**
/// Ce modèle représente une notification envoyée à un utilisateur (Citoyen, PME, etc.).
/// Les notifications permettent d'alerter en temps réel les utilisateurs sur des événements clés,
/// comme l'affectation d'un signalement, la modification du statut d'une collecte, ou un nouvel achat.
/// 
/// **Position dans l'Architecture Clean :**
/// Couche **Data (modèles)** de la feature `notifications`.
class NotificationModel {
  final String id;
  final String userId;
  final String type; // e.g. 'info', 'success', 'warning'
  final String title;
  final String message;
  final String? relatedEntityType;
  final String? relatedEntityId;
  final bool isRead;
  final DateTime? readAt;
  final String priority; // 'low', 'medium', 'high'
  final String? actionUrl;
  final Map<String, dynamic>? metadata;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.message,
    this.relatedEntityType,
    this.relatedEntityId,
    this.isRead = false,
    this.readAt,
    this.priority = 'medium',
    this.actionUrl,
    this.metadata,
    this.createdAt,
    this.updatedAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] as String,
      userId: json['user_id'] as String? ?? json['userId'] as String? ?? '',
      type: json['type'] as String? ?? 'info',
      title: json['title'] as String? ?? '',
      message: json['message'] as String? ?? '',
      relatedEntityType: json['relatedentity_type'] as String? ?? json['relatedEntity_type'] as String?,
      relatedEntityId: json['relatedentity_id'] as String? ?? json['relatedEntity_id'] as String?,
      isRead: json['isread'] as bool? ?? json['isRead'] as bool? ?? false,
      readAt: json['readat'] != null 
          ? DateTime.tryParse(json['readat'] as String) 
          : (json['readAt'] != null ? DateTime.tryParse(json['readAt'] as String) : null),
      priority: json['priority'] as String? ?? 'medium',
      actionUrl: json['actionurl'] as String? ?? json['actionUrl'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>?,
      createdAt: json['createdat'] != null 
          ? DateTime.tryParse(json['createdat'] as String) 
          : (json['createdAt'] != null ? DateTime.tryParse(json['createdAt'] as String) : null),
      updatedAt: json['updatedat'] != null 
          ? DateTime.tryParse(json['updatedat'] as String) 
          : (json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt'] as String) : null),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'type': type,
      'title': title,
      'message': message,
      'relatedentity_type': relatedEntityType,
      'relatedentity_id': relatedEntityId,
      'isread': isRead,
      'readat': readAt?.toIso8601String(),
      'priority': priority,
      'actionurl': actionUrl,
      'metadata': metadata,
      'createdat': createdAt?.toIso8601String(),
      'updatedat': updatedAt?.toIso8601String(),
    };
  }

  NotificationModel copyWith({
    String? id,
    String? userId,
    String? type,
    String? title,
    String? message,
    String? relatedEntityType,
    String? relatedEntityId,
    bool? isRead,
    DateTime? readAt,
    String? priority,
    String? actionUrl,
    Map<String, dynamic>? metadata,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      title: title ?? this.title,
      message: message ?? this.message,
      relatedEntityType: relatedEntityType ?? this.relatedEntityType,
      relatedEntityId: relatedEntityId ?? this.relatedEntityId,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      priority: priority ?? this.priority,
      actionUrl: actionUrl ?? this.actionUrl,
      metadata: metadata ?? this.metadata,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
