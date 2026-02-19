import 'package:flutter/material.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../core/theme/app_theme.dart';
import '../utils/kpi_utils.dart';

class PersonalKpiStats extends StatelessWidget {
  final int daysWorked;
  final double totalHours;
  final double averageHoursPerDay;

  const PersonalKpiStats({
    super.key,
    required this.daysWorked,
    required this.totalHours,
    required this.averageHoursPerDay,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: StatCard(
                icon: Icons.calendar_today_rounded,
                value: '$daysWorked',
                label: 'Jours travaillés',
                iconColor: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: StatCard(
                icon: Icons.access_time_rounded,
                value: formatDuration(totalHours),
                label: 'Total heures',
                iconColor: AppTheme.successColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: StatCard(
                icon: Icons.trending_up_rounded,
                value: formatDuration(averageHoursPerDay),
                label: 'Moyenne / jour',
                iconColor: AppTheme.accentColor,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: const SizedBox.shrink(),
            ),
          ],
        ),
      ],
    );
  }
}
