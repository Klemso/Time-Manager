import 'package:flutter_bloc/flutter_bloc.dart';
import 'personal_kpi_event.dart';
import 'personal_kpi_state.dart';
import '../models/personal_kpi.dart';
import '../repositories/kpi_repository.dart';

class PersonalKpiBloc extends Bloc<PersonalKpiEvent, PersonalKpiState> {
  final KpiRepository _kpiRepository;

  PersonalKpiBloc({
    required KpiRepository kpiRepository,
  })  : _kpiRepository = kpiRepository,
        super(PersonalKpiInitial()) {
    on<LoadPersonalKpi>(_onLoadPersonalKpi);
    on<RefreshPersonalKpi>(_onRefreshPersonalKpi);
    on<UpdateClockEntry>(_onUpdateClockEntry);
    on<DeleteClockEntry>(_onDeleteClockEntry);
    on<ResetPersonalKpi>(_onResetPersonalKpi);
  }

  Future<void> _onLoadPersonalKpi(
    LoadPersonalKpi event,
    Emitter<PersonalKpiState> emit,
  ) async {
    PersonalKpi? currentKpi;
    if (state is PersonalKpiLoaded) {
      currentKpi = (state as PersonalKpiLoaded).kpi;
    } else if (state is PersonalKpiUpdating) {
      currentKpi = (state as PersonalKpiUpdating).kpi;
    } else if (state is PersonalKpiUpdateSuccess) {
      currentKpi = (state as PersonalKpiUpdateSuccess).updatedKpi;
    } else if (state is PersonalKpiLoading) {
      currentKpi = (state as PersonalKpiLoading).oldKpi;
    } else if (state is PersonalKpiError) {
      currentKpi = (state as PersonalKpiError).oldKpi;
    }

    emit(PersonalKpiLoading(oldKpi: currentKpi));

    try {
      final kpi = await _kpiRepository.getPersonalKpi(
        period: event.period,
        date: event.date,
      );
      emit(PersonalKpiLoaded(kpi));
    } catch (e) {
      emit(PersonalKpiError(e.toString(), oldKpi: currentKpi));
    }
  }

  Future<void> _onRefreshPersonalKpi(
    RefreshPersonalKpi event,
    Emitter<PersonalKpiState> emit,
  ) async {
    try {
      final kpi = await _kpiRepository.getPersonalKpi(
        period: event.period,
        date: event.date,
      );
      emit(PersonalKpiLoaded(kpi));
    } catch (e) {
      emit(PersonalKpiError(e.toString())); 
    }
  }

  Future<void> _onUpdateClockEntry(
    UpdateClockEntry event,
    Emitter<PersonalKpiState> emit,
  ) async {
    final currentState = state;
    PersonalKpi? kpiToUpdate;

    if (currentState is PersonalKpiLoaded) kpiToUpdate = currentState.kpi;
    else if (currentState is PersonalKpiUpdateSuccess) kpiToUpdate = currentState.updatedKpi;
    
    if (kpiToUpdate != null) {
      emit(PersonalKpiUpdating(kpiToUpdate, event.clockId));
      
      try {
        await _kpiRepository.updateClockEntry(event.clockId, event.updates);
        
        final updatedKpi = await _kpiRepository.getPersonalKpi(
          period: event.currentPeriod
        );
        
        emit(PersonalKpiUpdateSuccess(updatedKpi));
        
        await Future.delayed(const Duration(milliseconds: 500));
        emit(PersonalKpiLoaded(updatedKpi));
      } catch (e) {
        emit(PersonalKpiError('Erreur update: ${e.toString()}', oldKpi: kpiToUpdate));
        emit(PersonalKpiLoaded(kpiToUpdate));
      }
    }
  }

  Future<void> _onDeleteClockEntry(
    DeleteClockEntry event,
    Emitter<PersonalKpiState> emit,
  ) async {
    final currentState = state;
    PersonalKpi? kpiToUpdate;

    if (currentState is PersonalKpiLoaded) kpiToUpdate = currentState.kpi;
    else if (currentState is PersonalKpiUpdateSuccess) kpiToUpdate = currentState.updatedKpi;
    
    if (kpiToUpdate != null) {
      emit(PersonalKpiUpdating(kpiToUpdate, event.clockId));
      
      try {
        await _kpiRepository.deleteClockEntry(event.clockId);
        
        final updatedKpi = await _kpiRepository.getPersonalKpi(
          period: event.currentPeriod
        );
        
        emit(PersonalKpiUpdateSuccess(updatedKpi));
        
        await Future.delayed(const Duration(milliseconds: 500));
        emit(PersonalKpiLoaded(updatedKpi));
      } catch (e) {
        emit(PersonalKpiError('Erreur suppression: ${e.toString()}', oldKpi: kpiToUpdate));
        emit(PersonalKpiLoaded(kpiToUpdate));
      }
    }
  }

  void _onResetPersonalKpi(
    ResetPersonalKpi event,
    Emitter<PersonalKpiState> emit,
  ) {
    emit(PersonalKpiInitial());
  }
}