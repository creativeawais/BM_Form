class AppNotification {
  const AppNotification({
    required this.id,
    required this.farmId,
    required this.isRead,
    required this.createdAt,
    this.userId,
    this.type,
    this.titleUrdu,
    this.bodyUrdu,
    this.relatedTable,
    this.relatedId,
    this.scheduledFor,
  });

  factory AppNotification.fromMap(Map<String, dynamic> map) {
    return AppNotification(
      id: map['id'] as String,
      farmId: map['farm_id'] as String,
      userId: map['user_id'] as String?,
      type: map['type'] as String?,
      titleUrdu: map['title_urdu'] as String?,
      bodyUrdu: map['body_urdu'] as String?,
      relatedTable: map['related_table'] as String?,
      relatedId: map['related_id'] as String?,
      isRead: map['is_read'] as bool,
      createdAt: DateTime.parse(map['created_at'] as String),
      scheduledFor: map['scheduled_for'] != null ? DateTime.parse(map['scheduled_for'] as String) : null,
    );
  }

  final String id;
  final String farmId;
  final String? userId;
  final String? type;
  final String? titleUrdu;
  final String? bodyUrdu;
  final String? relatedTable;
  final String? relatedId;
  final bool isRead;
  final DateTime createdAt;
  final DateTime? scheduledFor;

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      farmId: farmId,
      userId: userId,
      type: type,
      titleUrdu: titleUrdu,
      bodyUrdu: bodyUrdu,
      relatedTable: relatedTable,
      relatedId: relatedId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
      scheduledFor: scheduledFor,
    );
  }
}
