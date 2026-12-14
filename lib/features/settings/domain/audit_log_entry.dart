class AuditLogEntry {
  const AuditLogEntry({
    required this.id,
    required this.tableName,
    required this.recordId,
    required this.action,
    required this.oldValues,
    required this.newValues,
    required this.performedBy,
    required this.createdAt,
    this.performedByName,
  });

  factory AuditLogEntry.fromMap(Map<String, dynamic> map) {
    return AuditLogEntry(
      id: map['id'] as String,
      tableName: map['table_name'] as String,
      recordId: map['record_id'] as String?,
      action: map['action'] as String,
      oldValues: map['old_values'] as Map<String, dynamic>?,
      newValues: map['new_values'] as Map<String, dynamic>?,
      performedBy: map['performed_by'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  final String id;
  final String tableName;
  final String? recordId;
  final String action;
  final Map<String, dynamic>? oldValues;
  final Map<String, dynamic>? newValues;
  final String? performedBy;
  final DateTime createdAt;
  final String? performedByName;

  AuditLogEntry copyWithPerformerName(String? name) {
    return AuditLogEntry(
      id: id,
      tableName: tableName,
      recordId: recordId,
      action: action,
      oldValues: oldValues,
      newValues: newValues,
      performedBy: performedBy,
      createdAt: createdAt,
      performedByName: name,
    );
  }
}
