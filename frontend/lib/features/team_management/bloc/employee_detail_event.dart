import 'package:equatable/equatable.dart';
import '../../../../core/models/user.dart';
import '../../../../core/widgets/period_filter_bar.dart';

abstract class EmployeeDetailEvent extends Equatable {
  const EmployeeDetailEvent();

  @override
  List<Object?> get props => [];
}

class LoadEmployeeDetails extends EmployeeDetailEvent {
  final User user;
  final DateTime? startDate;
  final DateTime? endDate;
  final TimeRangeFilter filter;

  const LoadEmployeeDetails({
    required this.user,
    this.startDate,
    this.endDate,
    this.filter = TimeRangeFilter.week,
  });

  @override
  List<Object?> get props => [user, startDate, endDate, filter];
}
