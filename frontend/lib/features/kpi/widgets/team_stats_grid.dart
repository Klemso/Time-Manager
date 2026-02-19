import 'package:flutter/material.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../core/theme/app_theme.dart';
import '../utils/kpi_utils.dart';

class TeamStatsGrid extends StatelessWidget {
  final int activeMembers;
  final int inactiveMembers;
  final double averageHoursPerMember;
  final int totalMembers;

  const TeamStatsGrid({
    super.key,
    required this.activeMembers,
    required this.inactiveMembers,
    required this.averageHoursPerMember,
    required this.totalMembers,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: StatCard(
                icon: Icons.check_circle_rounded,
                value: '$activeMembers',
                label: 'Membres actifs',
                iconColor: AppTheme.successColor,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: StatCard(
                icon: Icons.cancel_rounded,
                value: '$inactiveMembers',
                label: 'Inactifs',
                iconColor: AppTheme.errorColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: StatCard(
                icon: Icons.access_time_rounded,
                value: formatDuration(averageHoursPerMember),
                label: 'Moy. h/membre',
                iconColor: AppTheme.accentColor,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: StatCard(
                icon: Icons.people_rounded,
                value: '$totalMembers',
                label: 'Total équipe',
                iconColor: AppTheme.infoColor,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
