import 'package:equatable/equatable.dart';

abstract class TeamKpiEvent extends Equatable {
  const TeamKpiEvent();

  @override
  List<Object?> get props => [];
}


class LoadTeamKpi extends TeamKpiEvent {
  final String period;
  final DateTime? date; 

  const LoadTeamKpi({
    this.period = 'week',
    this.date,
  });

  @override
  List<Object?> get props => [period, date];
}

class RefreshTeamKpi extends TeamKpiEvent {
  final String period;
  final DateTime? date; 

  const RefreshTeamKpi({
    this.period = 'week',
    this.date,
  });

  @override
  List<Object?> get props => [period, date];
}

class ResetTeamKpi extends TeamKpiEvent {
  const ResetTeamKpi();
}
