import 'package:equatable/equatable.dart';

abstract class ClockActionEvent extends Equatable {
  const ClockActionEvent();

  @override
  List<Object?> get props => [];
}

class LoadCurrentStatus extends ClockActionEvent {
  final String userId;
  const LoadCurrentStatus(this.userId);

  @override
  List<Object?> get props => [userId];
}

class ClockInRequested extends ClockActionEvent {
  final String? note;
  const ClockInRequested({this.note});

  @override
  List<Object?> get props => [note];
}

class ClockOutRequested extends ClockActionEvent {
  final String? note;
  const ClockOutRequested({this.note});

  @override
  List<Object?> get props => [note];
}