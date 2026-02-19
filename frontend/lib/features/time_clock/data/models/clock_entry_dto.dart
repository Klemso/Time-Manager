import '../../domain/entities/clock_entry.dart';

class ClockEntryDto extends ClockEntry {
  const ClockEntryDto({
    required super.id,
    required super.userId,
    required super.type,
    required super.timestamp,
    super.note,
  });

  factory ClockEntryDto.fromJson(Map<String, dynamic> json) {
    return ClockEntryDto(
      id: json['id'] as String,
      userId: json['user'] as String,
      type: json['type'] == 'IN' ? ClockType.clockIn : ClockType.clockOut,
      timestamp: DateTime.parse(json['timestamp'] as String).toLocal(),
      note: json['note'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user': userId,
      'type': type == ClockType.clockIn ? 'IN' : 'OUT',
      'timestamp': timestamp.toUtc().toIso8601String(),
      'note': note,
    };
  }
}