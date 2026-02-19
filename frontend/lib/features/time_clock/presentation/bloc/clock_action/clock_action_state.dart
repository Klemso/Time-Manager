import 'package:equatable/equatable.dart';
import '../../../domain/entities/clock_entry.dart';

abstract class ClockActionState extends Equatable {
  const ClockActionState();

  @override
  List<Object?> get props => [];
}

class ClockActionInitial extends ClockActionState {}

class ClockActionLoading extends ClockActionState {}

class ClockActionLoaded extends ClockActionState {
  final bool isClockedIn;
  final ClockEntry? lastEntry;

  const ClockActionLoaded({
    required this.isClockedIn,
    this.lastEntry,
  });

  @override
  List<Object?> get props => [isClockedIn, lastEntry];
}

class ClockActionSuccess extends ClockActionState {
  final String message;
  const ClockActionSuccess(this.message);

  @override
  List<Object?> get props => [message];
}

class ClockActionError extends ClockActionState {
  final String message;
  const ClockActionError(this.message);

  @override
  List<Object?> get props => [message];
}