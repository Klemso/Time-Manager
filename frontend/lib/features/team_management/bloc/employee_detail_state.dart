import 'package:equatable/equatable.dart';
import '../../../../core/models/user.dart';
import '../../../../features/time_clock/domain/entities/clock_entry.dart';

abstract class EmployeeDetailState extends Equatable {
  const EmployeeDetailState();

  @override
  List<Object?> get props => [];
}

class EmployeeDetailInitial extends EmployeeDetailState {}

class EmployeeDetailLoading extends EmployeeDetailState {}

class EmployeeDetailLoaded extends EmployeeDetailState {
  final User user;
  final List<ClockEntry> entries;
  final Map<String, String> stats;
  final double latenessRate;
  final List<Map<String, dynamic>> chartData;
  final DateTime startDate;
  final DateTime endDate;

  const EmployeeDetailLoaded({
    required this.user,
    required this.entries,
    required this.stats,
    this.latenessRate = 0.0,
    required this.chartData,
    required this.startDate,
    required this.endDate,
  });

  @override
  List<Object?> get props =>
      [user, entries, stats, latenessRate, chartData, startDate, endDate];
}

class EmployeeDetailError extends EmployeeDetailState {
  final String message;

  const EmployeeDetailError(this.message);

  @override
  List<Object?> get props => [message];
}
