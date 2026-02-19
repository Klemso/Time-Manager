import 'package:equatable/equatable.dart';
import '../models/personal_kpi.dart';

abstract class PersonalKpiState extends Equatable {
  const PersonalKpiState();

  @override
  List<Object?> get props => [];
}

/// État initial
class PersonalKpiInitial extends PersonalKpiState {}

/// État de chargement
class PersonalKpiLoading extends PersonalKpiState {
  final PersonalKpi? oldKpi;

  const PersonalKpiLoading({this.oldKpi});

  @override
  List<Object?> get props => [oldKpi];
}

/// État de succès avec données
class PersonalKpiLoaded extends PersonalKpiState {
  final PersonalKpi kpi;

  const PersonalKpiLoaded(this.kpi);

  @override
  List<Object?> get props => [kpi];
}

/// État d'erreur
class PersonalKpiError extends PersonalKpiState {
  final String message;
  final PersonalKpi? oldKpi; // Optionnel : pour afficher les données même en cas d'erreur

  const PersonalKpiError(this.message, {this.oldKpi});

  @override
  List<Object?> get props => [message, oldKpi];
}

/// État de mise à jour d'une entrée en cours
class PersonalKpiUpdating extends PersonalKpiState {
  final PersonalKpi kpi;
  final String updatingClockId;

  const PersonalKpiUpdating(this.kpi, this.updatingClockId);

  @override
  List<Object?> get props => [kpi, updatingClockId];
}

/// État de mise à jour réussie
class PersonalKpiUpdateSuccess extends PersonalKpiState {
  final PersonalKpi updatedKpi;

  const PersonalKpiUpdateSuccess(this.updatedKpi);

  @override
  List<Object?> get props => [updatedKpi];
}