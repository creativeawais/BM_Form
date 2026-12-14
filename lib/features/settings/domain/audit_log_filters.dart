class AuditLogFilters {
  const AuditLogFilters({this.tableName, this.from, this.to});

  final String? tableName;
  final DateTime? from;
  final DateTime? to;

  AuditLogFilters copyWith({
    String? tableName,
    DateTime? from,
    DateTime? to,
    bool clearTableName = false,
    bool clearRange = false,
  }) {
    return AuditLogFilters(
      tableName: clearTableName ? null : (tableName ?? this.tableName),
      from: clearRange ? null : (from ?? this.from),
      to: clearRange ? null : (to ?? this.to),
    );
  }
}
