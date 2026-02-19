import 'package:equatable/equatable.dart';
import '../models/team_kpi.dart';

abstract class TeamKpiState extends Equatable {
  const TeamKpiState();

  @override
  List<Object?> get props => [];
}

/// État initial
class TeamKpiInitial extends TeamKpiState {}

/// État de chargement
class TeamKpiLoading extends TeamKpiState {
  final TeamKpi? oldKpi;

  const TeamKpiLoading({this.oldKpi});

  @override
  List<Object?> get props => [oldKpi];
}

/// État de succès avec données
class TeamKpiLoaded extends TeamKpiState {
  final TeamKpi kpi;

  const TeamKpiLoaded(this.kpi);

  @override
  List<Object?> get props => [kpi];
}

/// État quand le manager n'a pas d'équipe
class TeamKpiNoTeam extends TeamKpiState {}

/// État d'erreur
class TeamKpiError extends TeamKpiState {
  final String message;
  final TeamKpi? oldKpi;

  const TeamKpiError(this.message, {this.oldKpi});

  @override
  List<Object?> get props => [message, oldKpi];
}