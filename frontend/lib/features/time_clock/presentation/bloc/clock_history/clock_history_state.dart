import 'package:equatable/equatable.dart';
import '../../../domain/entities/clock_entry.dart';

abstract class ClockHistoryState extends Equatable {
  const ClockHistoryState();

  @override
  List<Object?> get props => [];
}

class HistoryInitial extends ClockHistoryState {}

class HistoryLoading extends ClockHistoryState {}

class HistoryLoaded extends ClockHistoryState {
  final List<ClockEntry> entries;

  const HistoryLoaded(this.entries);

  @override
  List<Object?> get props => [entries];
}

class HistoryError extends ClockHistoryState {
  final String message;

  const HistoryError(this.message);

  @override
  List<Object?> get props => [message];
}