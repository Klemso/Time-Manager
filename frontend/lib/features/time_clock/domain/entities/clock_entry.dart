import 'package:equatable/equatable.dart';

enum ClockType { clockIn, clockOut }

class ClockEntry extends Equatable {
  final String id;
  final String userId;
  final ClockType type;
  final DateTime timestamp;
  final String? note;

  const ClockEntry({
    required this.id,
    required this.userId,
    required this.type,
    required this.timestamp,
    this.note,
  });

  @override
  List<Object?> get props => [id, userId, type, timestamp, note];
}