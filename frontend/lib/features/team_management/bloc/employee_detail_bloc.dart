import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/utils/hour_calculator.dart';
import '../../../../core/utils/api_result.dart';
import '../../../../core/widgets/period_filter_bar.dart';
import '../../../../core/models/user.dart';
import '../../time_clock/domain/repositories/i_clock_repository.dart';
import '../../time_clock/domain/entities/clock_entry.dart';
import '../../admin_dashboard/repositories/admin_dashboard_repository.dart';
import 'employee_detail_event.dart';
import 'employee_detail_state.dart';

class EmployeeDetailBloc
    extends Bloc<EmployeeDetailEvent, EmployeeDetailState> {
  final IClockRepository _clockRepository;
  final AdminDashboardRepository? _adminRepository;

  EmployeeDetailBloc({
    required IClockRepository clockRepository,
    AdminDashboardRepository? adminRepository,
  })  : _clockRepository = clockRepository,
        _adminRepository = adminRepository,
        super(EmployeeDetailInitial()) {
    on<LoadEmployeeDetails>(_onLoadEmployeeDetails);
  }

  Future<void> _onLoadEmployeeDetails(
    LoadEmployeeDetails event,
    Emitter<EmployeeDetailState> emit,
  ) async {
    emit(EmployeeDetailLoading());

    // 1. CHARGER LE PROFIL COMPLET DE L'UTILISATEUR si possible
    User fullUser = event.user;
    try {
      if (_adminRepository != null) {
        final usersResult = await _adminRepository!.getAllUsers();
        if (usersResult is ApiSuccess<List<User>>) {
          final users = usersResult.data;
          final foundUser = users.firstWhere(
            (u) => u.id == event.user.id,
            orElse: () => event.user,
          );
          fullUser = foundUser;
        }
      }
    } catch (e) {
      // En cas d'erreur (ex: pas internet), on garde l'user partiel
      print("Erreur chargement user detail: $e");
    }

    final now = DateTime.now();
    final startDate =
        event.startDate ?? now.subtract(Duration(days: now.weekday - 1));
    final endDate = event.endDate ?? now;

    final result = await _clockRepository.getHistory(
      userId: fullUser.id,
      startDate: startDate,
      endDate: endDate,
      fetchAll: true,
    );

    if (result is ApiSuccess<List<ClockEntry>>) {
      final entries = result.data;

      final rawStats = HourCalculator.calculateStats(entries);
      final formattedStats = HourCalculator.formatStats(rawStats);

      final totalHours = rawStats['Heures Total'] as double? ?? 0.0;

      String periodKey = 'week';
      switch (event.filter) {
        case TimeRangeFilter.day:
          periodKey = 'day';
          break;
        case TimeRangeFilter.week:
          periodKey = 'week';
          break;
        case TimeRangeFilter.month:
          periodKey = 'month';
          break;
        case TimeRangeFilter.year:
          periodKey = 'year';
          break;
      }

      formattedStats['Taux de présence'] =
          HourCalculator.calculateProductivityRate(totalHours, periodKey);

      final duration = endDate.difference(startDate).inDays;
      final groupByMonth = duration > 31;

      final chartDataMap = HourCalculator.calculateGroupedHours(
        entries,
        groupByMonth: groupByMonth,
      );

      final chartData = <Map<String, dynamic>>[];

      DateTime current = groupByMonth
          ? DateTime(startDate.year, startDate.month, 1)
          : DateTime(startDate.year, startDate.month, startDate.day);

      bool isAfterEnd(DateTime date) {
        if (groupByMonth) {
          return date.year > endDate.year ||
              (date.year == endDate.year && date.month > endDate.month);
        }
        return date.year > endDate.year ||
            (date.year == endDate.year && date.month > endDate.month) ||
            (date.year == endDate.year &&
                date.month == endDate.month &&
                date.day > endDate.day);
      }

      while (!isAfterEnd(current)) {
        double hours = 0.0;

        final match = chartDataMap.keys.firstWhere(
          (k) => groupByMonth
              ? (k.year == current.year && k.month == current.month)
              : (k.year == current.year &&
                  k.month == current.month &&
                  k.day == current.day),
          orElse: () => DateTime(0),
        );

        if (match.year != 0) {
          hours = chartDataMap[match]!;
        }

        final label = groupByMonth
            ? DateFormat('MMM').format(current)
            : DateFormat('dd/MM').format(current);

        chartData.add({
          'label': label,
          'value': hours,
        });

        if (groupByMonth) {
          current = DateTime(current.year, current.month + 1, 1);
        } else {
          current = current.add(const Duration(days: 1));
        }
      }

      final latenessRateRaw = rawStats['latenessRateRaw'] as double? ?? 0.0;

      emit(EmployeeDetailLoaded(
        user: fullUser, // <--- On utilise l'utilisateur complet ici
        entries: entries,
        stats: formattedStats,
        latenessRate: latenessRateRaw,
        chartData: chartData,
        startDate: startDate,
        endDate: endDate,
      ));
    } else if (result is ApiFailure) {
      emit(EmployeeDetailError((result as ApiFailure).message));
    }
  }
}
