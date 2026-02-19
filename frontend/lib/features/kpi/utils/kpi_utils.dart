import 'package:intl/intl.dart';

double calculateMaxY(List<double> values) {
  if (values.isEmpty) return 50;
  final max = values.reduce((a, b) => a > b ? a : b);
  return (max * 1.2).ceilToDouble();
}

String formatDuration(double totalHours) {
  int minutes = (totalHours * 60).round();
  int h = minutes ~/ 60;
  int m = minutes % 60;
  return '${h}h ${m.toString().padLeft(2, '0')}min';
}

List<double> generateWeeklyHours(dynamic members) {
  if (members == null || members.isEmpty) return [];
  final sortedMembers = List.from(members)..sort((a, b) {
    final aHours = a.totalHours ?? 0.0;
    final bHours = b.totalHours ?? 0.0;
    return bHours.compareTo(aHours);
  });
  final topMembers = sortedMembers.take(5).toList();
  return topMembers.map<double>((m) => (m.totalHours ?? 0.0) as double).toList();
}

String formatWeekRange(DateTime startDate) {
  final endDate = startDate.add(const Duration(days: 6));
  final formatter = DateFormat('d MMM', 'fr_FR');
  final yearFormatter = DateFormat('yyyy');
  
  if (startDate.year == endDate.year) {
    return '${formatter.format(startDate)} - ${formatter.format(endDate)} ${yearFormatter.format(startDate)}';
  }
  return '${formatter.format(startDate)} ${yearFormatter.format(startDate)} - ${formatter.format(endDate)} ${yearFormatter.format(endDate)}';
}

String formatMonthRange(DateTime date) {
  final formatter = DateFormat('MMMM yyyy', 'fr_FR');
  return formatter.format(date);
}

(DateTime, DateTime) getWeekRange(DateTime referenceDate) {
  final monday = referenceDate.subtract(Duration(days: referenceDate.weekday - 1));
  final sunday = monday.add(const Duration(days: 6));
  return (DateTime(monday.year, monday.month, monday.day),
          DateTime(sunday.year, sunday.month, sunday.day));
}

(DateTime, DateTime) getMonthRange(DateTime referenceDate) {
  final firstDay = DateTime(referenceDate.year, referenceDate.month, 1);
  final lastDay = DateTime(referenceDate.year, referenceDate.month + 1, 0);
  return (firstDay, lastDay);
}
