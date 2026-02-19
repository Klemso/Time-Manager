import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/utils/api_result.dart';
import '../../../domain/entities/clock_entry.dart';
import '../../../domain/repositories/i_clock_repository.dart';
import 'clock_history_event.dart';
import 'clock_history_state.dart';

class ClockHistoryBloc extends Bloc<ClockHistoryEvent, ClockHistoryState> {
  final IClockRepository _repository;

  ClockHistoryBloc(this._repository) : super(HistoryInitial()) {
    on<LoadHistory>(_onLoadHistory);
    on<ResetClockHistory>(_onResetClockHistory);
  }

  Future<void> _onLoadHistory(
      LoadHistory event, Emitter<ClockHistoryState> emit) async {
    emit(HistoryLoading());

    final result = await _repository.getHistory(
      userId: event.userId,
      startDate: event.start,
      endDate: event.end,
      fetchAll: event.fetchAll,
    );

    if (result is ApiSuccess<List<ClockEntry>>) {
      emit(HistoryLoaded(result.data));
    } else if (result is ApiFailure) {
      emit(HistoryError((result as ApiFailure).message));
    }
  }

  void _onResetClockHistory(
    ResetClockHistory event,
    Emitter<ClockHistoryState> emit,
  ) {
    emit(HistoryInitial());
  }
}
