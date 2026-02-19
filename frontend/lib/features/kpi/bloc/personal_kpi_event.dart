import 'package:equatable/equatable.dart';

abstract class PersonalKpiEvent extends Equatable {
  const PersonalKpiEvent();

  @override
  List<Object?> get props => [];
}

class LoadPersonalKpi extends PersonalKpiEvent {
  final String period; 
  final DateTime? date;

  const LoadPersonalKpi({
    this.period = 'week',
    this.date,
  });

  @override
  List<Object?> get props => [period, date];
}

class RefreshPersonalKpi extends PersonalKpiEvent {
  final String period;
  final DateTime? date;

  const RefreshPersonalKpi({
    this.period = 'week',
    this.date,
  });

  @override
  List<Object?> get props => [period, date];
}

class UpdateClockEntry extends PersonalKpiEvent {
  final String clockId;
  final Map<String, dynamic> updates;
  final String currentPeriod;

  const UpdateClockEntry({
    required this.clockId,
    required this.updates,
    this.currentPeriod = 'week',
  });

  @override
  List<Object?> get props => [clockId, updates, currentPeriod];
}

class DeleteClockEntry extends PersonalKpiEvent {
  final String clockId;
  final String currentPeriod;

  const DeleteClockEntry({
    required this.clockId,
    this.currentPeriod = 'week',
  });

  @override
  List<Object?> get props => [clockId, currentPeriod];
}

class ResetPersonalKpi extends PersonalKpiEvent {
  const ResetPersonalKpi();
}
