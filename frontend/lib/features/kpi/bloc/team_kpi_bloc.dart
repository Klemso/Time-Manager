import 'package:flutter_bloc/flutter_bloc.dart';
import 'team_kpi_event.dart';
import 'team_kpi_state.dart';
import '../models/team_kpi.dart';
import '../repositories/kpi_repository.dart';

class TeamKpiBloc extends Bloc<TeamKpiEvent, TeamKpiState> {
  final KpiRepository _kpiRepository;

  TeamKpiBloc({
    required KpiRepository kpiRepository,
  })  : _kpiRepository = kpiRepository,
        super(TeamKpiInitial()) {
    on<LoadTeamKpi>(_onLoadTeamKpi);
    on<RefreshTeamKpi>(_onRefreshTeamKpi);
    on<ResetTeamKpi>(_onResetTeamKpi);
  }

  Future<void> _onLoadTeamKpi(
    LoadTeamKpi event,
    Emitter<TeamKpiState> emit,
  ) async {
    TeamKpi? currentKpi;
    if (state is TeamKpiLoaded) {
      currentKpi = (state as TeamKpiLoaded).kpi;
    } else if (state is TeamKpiLoading) {
      currentKpi = (state as TeamKpiLoading).oldKpi;
    } else if (state is TeamKpiError) {
      currentKpi = (state as TeamKpiError).oldKpi;
    }

    emit(TeamKpiLoading(oldKpi: currentKpi));

    try {
      final kpi = await _kpiRepository.getTeamKpi(
        period: event.period,
        date: event.date,
      );
      if (kpi != null) {
        emit(TeamKpiLoaded(kpi));
      } else {
        emit(TeamKpiNoTeam());
      }
    } catch (e) {
      emit(TeamKpiError(e.toString(), oldKpi: currentKpi));
    }
  }

  Future<void> _onRefreshTeamKpi(
    RefreshTeamKpi event,
    Emitter<TeamKpiState> emit,
  ) async {
    try {
      final kpi = await _kpiRepository.getTeamKpi(
        period: event.period,
        date: event.date,
      );
      if (kpi != null) {
        emit(TeamKpiLoaded(kpi));
      } else {
        emit(TeamKpiNoTeam());
      }
    } catch (e) {
      emit(TeamKpiError(e.toString()));
    }
  }

  void _onResetTeamKpi(
    ResetTeamKpi event,
    Emitter<TeamKpiState> emit,
  ) {
    emit(TeamKpiInitial());
  }
}