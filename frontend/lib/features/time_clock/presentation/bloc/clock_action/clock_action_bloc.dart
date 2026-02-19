import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/utils/api_result.dart';
import '../../../domain/entities/clock_entry.dart';
import '../../../domain/repositories/i_clock_repository.dart';
import 'clock_action_event.dart';
import 'clock_action_state.dart';

class ClockActionBloc extends Bloc<ClockActionEvent, ClockActionState> {
  final IClockRepository _repository;

  ClockActionBloc(this._repository) : super(ClockActionInitial()) {
    on<LoadCurrentStatus>(_onLoadStatus);
    on<ClockInRequested>(_onClockIn);
    on<ClockOutRequested>(_onClockOut);
  }

  Future<void> _onLoadStatus(
    LoadCurrentStatus event, 
    Emitter<ClockActionState> emit
  ) async {
    emit(ClockActionLoading());
    
    final result = await _repository.getLastEntry(userId: event.userId);
    
    if (result is ApiSuccess<ClockEntry?>) {
      final entry = result.data;
      final isClockedIn = entry?.type == ClockType.clockIn;
      
      emit(ClockActionLoaded(
        isClockedIn: isClockedIn, 
        lastEntry: entry
      ));
    } else if (result is ApiFailure) {
      emit(ClockActionError((result as ApiFailure).message));
    }
  }

  Future<void> _onClockIn(
    ClockInRequested event, 
    Emitter<ClockActionState> emit
  ) async {
    emit(ClockActionLoading());
    final result = await _repository.clockIn(note: event.note);
    _handleResult(result, emit, "Pointage arrivée réussi");
  }

  Future<void> _onClockOut(
    ClockOutRequested event, 
    Emitter<ClockActionState> emit
  ) async {
    emit(ClockActionLoading());
    final result = await _repository.clockOut(note: event.note);
    _handleResult(result, emit, "Pointage départ réussi");
  }

  void _handleResult(
    ApiResult result, 
    Emitter<ClockActionState> emit, 
    String successMsg
  ) {
    if (result is ApiSuccess) {
      emit(ClockActionSuccess(successMsg));
    } else {
      emit(ClockActionError((result as ApiFailure).message));
    }
  }
}