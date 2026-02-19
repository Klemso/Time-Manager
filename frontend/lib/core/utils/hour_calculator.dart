import 'package:intl/intl.dart';
import '../models/models.dart';

class HourCalculator {
  static Map<String, dynamic> calculateStats(List<ClockEntry> clocks) {
    if (clocks.isEmpty) {
      return {
        'Heures Total': 0.0,
        'Moyenne/jour': 0.0,
        'Jours travaillés': 0,
        'Taux retard': '0%',
        'latenessRateRaw': 0.0,
      };
    }

    final Map<String, List<ClockEntry>> clocksByDay = {};
    for (var clock in clocks) {
      final day = DateFormat('yyyy-MM-dd').format(clock.timestamp.toLocal());
      clocksByDay.putIfAbsent(day, () => []).add(clock);
    }

    double totalHours = 0;
    int lateDays = 0;
    int daysWithArrival = 0; 

    for (var dayClocks in clocksByDay.values) {
      dayClocks.sort((a, b) => a.timestamp.compareTo(b.timestamp));

      double dayHours = 0;
      DateTime? lastIn;
      bool hasClockIn = false;

      if (dayClocks.isNotEmpty) {
        try {
          final firstIn = dayClocks.firstWhere(
            (c) => c.type == ClockType.clockIn,
          );
          
          hasClockIn = true;
          daysWithArrival++; 

          final localTime = firstIn.timestamp.toLocal();
          if (localTime.hour > 9 ||
              (localTime.hour == 9 && localTime.minute > 0)) {
            lateDays++;
          }
        } catch (e) {
          hasClockIn = false;
        }
      }

      for (var clock in dayClocks) {
        if (clock.type == ClockType.clockIn) {
          lastIn = clock.timestamp;
        } else if (clock.type == ClockType.clockOut && lastIn != null) {
          dayHours += clock.timestamp.difference(lastIn).inMinutes / 60;
          lastIn = null;
        }
      }

      if (dayHours > 0) {
        totalHours += dayHours;
      }
    }

    final int totalActiveDays = clocksByDay.length;
    final avgPerDay = totalActiveDays > 0 ? totalHours / totalActiveDays : 0.0;

    final latenessRate = daysWithArrival > 0 ? (lateDays / daysWithArrival * 100) : 0.0;

    return {
      'Heures Total': totalHours,
      'Moyenne/jour': avgPerDay,
      'Jours travaillés': totalActiveDays,
      'Taux retard': '${latenessRate.toStringAsFixed(0)}%',
      'latenessRateRaw': latenessRate,
    };
  }

  static double calculateProductivityPercentage(
      double totalHours, String period) {
    if (totalHours == 0) return 0.0;

    double expectedHours;

    switch (period) {
      case 'day':
        expectedHours = 7.0;
        break;
      case 'week':
        expectedHours = 35.0;
        break;
      case 'month':
        expectedHours = 151.0;
        break;
      case 'year':
        expectedHours = 1680.0;
        break;
      default:
        expectedHours = 35.0;
    }

    return (totalHours / expectedHours) * 100;
  }

  static String calculateProductivityRate(double totalHours, String period) {
    if (totalHours == 0) return '-';
    final rate = calculateProductivityPercentage(totalHours, period);
    return '${rate.toStringAsFixed(0)}%';
  }

  static Map<DateTime, double> calculateGroupedHours(
    List<ClockEntry> clocks, {
    bool groupByMonth = false,
  }) {
    final grouped = <DateTime, double>{};
    final Map<String, List<ClockEntry>> groupedClocks = {};
    for (var clock in clocks) {
      final localTime = clock.timestamp.toLocal();
      String key;

      if (groupByMonth) {
        key = DateFormat('yyyy-MM').format(localTime);
      } else {
        key = DateFormat('yyyy-MM-dd').format(localTime);
      }

      groupedClocks.putIfAbsent(key, () => []).add(clock);
    }

    for (var entry in groupedClocks.entries) {
      final entryClocks = entry.value;
      entryClocks.sort((a, b) => a.timestamp.compareTo(b.timestamp));

      double groupHours = 0;
      DateTime? lastIn;

      for (var clock in entryClocks) {
        if (clock.type == ClockType.clockIn) {
          lastIn = clock.timestamp;
        } else if (clock.type == ClockType.clockOut && lastIn != null) {
          groupHours += clock.timestamp.difference(lastIn).inMinutes / 60;
          lastIn = null;
        }
      }

      final date = DateTime.parse(entry.key + (groupByMonth ? '-01' : ''));
      grouped[date] = groupHours;
    }

    return grouped;
  }

  static Map<String, String> formatStats(Map<String, dynamic> stats) {
    return {
      'Heures Total':
          '${(stats['Heures Total'] as double).toStringAsFixed(1)}h',
      'Moyenne/jour':
          '${(stats['Moyenne/jour'] as double).toStringAsFixed(1)}h',
      'Jours travaillés': (stats['Jours travaillés'] as int).toString(),
    };
  }
}