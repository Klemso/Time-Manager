import 'package:equatable/equatable.dart';

abstract class ClockHistoryEvent extends Equatable {
  const ClockHistoryEvent();

  @override
  List<Object?> get props => [];
}

class LoadHistory extends ClockHistoryEvent {
  final String userId;
  final DateTime? start;
  final DateTime? end;

  final bool fetchAll;

  const LoadHistory({
    required this.userId,
    this.start,
    this.end,
    this.fetchAll = false,
  });

  @override
  List<Object?> get props => [userId, start, end, fetchAll];
}

class ResetClockHistory extends ClockHistoryEvent {
  const ResetClockHistory();
}
