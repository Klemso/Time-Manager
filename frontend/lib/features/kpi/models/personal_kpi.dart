class PersonalKpi {
  final String userId;
  final String username;
  final String email;
  final String role;
  final double totalHours;
  final int totalMinutes;
  final int daysWorked;
  final int entriesCount;
  final double averageHoursPerDay;
  final double latenessRate;
  final String period;
  final List<ClockEntryDetail> entries;

  PersonalKpi({
    required this.userId,
    required this.username,
    required this.email,
    required this.role,
    required this.totalHours,
    required this.totalMinutes,
    required this.daysWorked,
    required this.entriesCount,
    required this.averageHoursPerDay,
    required this.latenessRate,
    required this.period,
    required this.entries,
  });

  factory PersonalKpi.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>? ?? {};
    final kpi = json['kpi'] as Map<String, dynamic>? ?? {};
    final entriesJson = kpi['entries'] as List<dynamic>? ?? [];

    return PersonalKpi(
      userId: user['id'] as String? ?? '',
      username: user['username'] as String? ?? '',
      email: user['email'] as String? ?? '',
      role: user['role'] as String? ?? '',
      totalHours: (kpi['total_hours'] as num?)?.toDouble() ?? 0.0,
      totalMinutes: (kpi['total_minutes'] as num?)?.toInt() ?? 0,
      daysWorked: (kpi['days_worked'] as num?)?.toInt() ?? 0,
      entriesCount: (kpi['entries_count'] as num?)?.toInt() ?? 0,
      averageHoursPerDay:
          (kpi['average_hours_per_day'] as num?)?.toDouble() ?? 0.0,
      latenessRate: (kpi['lateness_rate'] as num?)?.toDouble() ?? 0.0,
      period: json['period'] as String? ?? 'week',
      entries: entriesJson
          .map((e) => ClockEntryDetail.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ClockEntryDetail {
  final String id;
  final String type;
  final DateTime timestamp;
  final String note;

  ClockEntryDetail({
    required this.id,
    required this.type,
    required this.timestamp,
    required this.note,
  });

  factory ClockEntryDetail.fromJson(Map<String, dynamic> json) {
    return ClockEntryDetail(
      id: json['id'] as String? ?? '',
      type: json['type'] as String? ?? '',
      timestamp: DateTime.parse(json['timestamp'] as String).toLocal(),
      note: json['note'] as String? ?? '',
    );
  }
}
