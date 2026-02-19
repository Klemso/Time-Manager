import 'package:flutter/material.dart';
import '../models/user.dart';
import '../models/team.dart';
import '../theme/app_theme.dart';

enum TimeRangeFilter {
  day,
  week,
  month,
  year,
}

class PeriodFilterBar extends StatelessWidget {
  final String? selectedUserId;
  final List<User>? users;
  final ValueChanged<String?>? onUserChanged;

  final String? selectedTeamId;
  final List<Team>? teams;
  final ValueChanged<String?>? onTeamChanged;

  final TimeRangeFilter timeFilter;
  final ValueChanged<TimeRangeFilter> onTimeFilterChanged;
  final VoidCallback onPreviousPeriod;
  final VoidCallback onNextPeriod;
  final bool canGoNext;
  final String periodLabel;
  final VoidCallback? onRefresh;

  const PeriodFilterBar({
    Key? key,
    this.selectedUserId,
    this.users,
    this.onUserChanged,
    this.selectedTeamId,
    this.teams,
    this.onTeamChanged,
    required this.timeFilter,
    required this.onTimeFilterChanged,
    required this.onPreviousPeriod,
    required this.onNextPeriod,
    required this.canGoNext,
    required this.periodLabel,
    this.onRefresh,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 768;

    return Material(
      type: MaterialType.transparency,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
        ),
        child: isMobile ? _buildMobileLayout(context) : _buildDesktopLayout(),
      ),
    );
  }

  Widget _buildMobileLayout(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (users != null && onUserChanged != null) ...[
          const Text(
            'Utilisateur :',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          _buildUserDropdown(),
          const SizedBox(height: 12),
        ],
        if (teams != null && onTeamChanged != null) ...[
          const Text(
            'Équipe :',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          _buildTeamDropdown(),
          const SizedBox(height: 12),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Période :',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            if (onRefresh != null)
              SizedBox(
                height: 36,
                child: IconButton(
                  icon: const Icon(Icons.refresh, size: 20),
                  onPressed: onRefresh,
                  tooltip: 'Actualiser',
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                    foregroundColor: AppTheme.primaryColor,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildTimeFilterChip(TimeRangeFilter.week, 'Semaine'),
              const SizedBox(width: 8),
              _buildTimeFilterChip(TimeRangeFilter.month, 'Mois'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: onPreviousPeriod,
                icon: const Icon(Icons.chevron_left),
                color: AppTheme.primaryColor,
                tooltip: 'Période précédente',
              ),
              Expanded(
                child: Text(
                  periodLabel,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              IconButton(
                onPressed: canGoNext ? onNextPeriod : null,
                icon: const Icon(Icons.chevron_right),
                color: canGoNext ? AppTheme.primaryColor : Colors.grey.shade300,
                tooltip: 'Période suivante',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopLayout() {
    return Row(
      children: [
        if (users != null && onUserChanged != null) ...[
          const Text(
            'Utilisateur :',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 12),
          Expanded(flex: 2, child: _buildUserDropdown()),
          const SizedBox(width: 12),
        ],
        if (teams != null && onTeamChanged != null) ...[
          const Text(
            'Équipe :',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 12),
          Expanded(flex: 2, child: _buildTeamDropdown()),
          const SizedBox(width: 12),
        ],
        const Text(
          'Période :',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(width: 8),
        _buildTimeFilterChip(TimeRangeFilter.week, 'Semaine'),
        const SizedBox(width: 8),
        _buildTimeFilterChip(TimeRangeFilter.month, 'Mois'),
        const SizedBox(width: 12),
        _buildPeriodNavigator(),
        const Spacer(),
        if (onRefresh != null)
          IconButton(
            icon: const Icon(Icons.refresh, size: 20),
            onPressed: onRefresh,
            tooltip: 'Actualiser',
            style: IconButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
            ),
          ),
      ],
    );
  }

  Widget _buildUserDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedUserId,
          isExpanded: true,
          isDense: true,
          items: users!
              .map((user) => DropdownMenuItem(
                    value: user.id,
                    child: Row(
                      children: [
                        // Indicateur de statut (point coloré)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: user.isActive ? Colors.green : Colors.red,
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Nom de l'utilisateur avec style adapté
                        Expanded(
                          child: Text(
                            user.fullName + (user.isActive ? '' : ' (Inactif)'),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: user.isActive ? Colors.black : Colors.grey,
                              fontStyle: user.isActive ? FontStyle.normal : FontStyle.italic,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ))
              .toList(),
          onChanged: onUserChanged,
        ),
      ),
    );
  }

  Widget _buildTeamDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedTeamId,
          isExpanded: true,
          isDense: true,
          items: teams!
              .map((team) => DropdownMenuItem(
                    value: team.id,
                    child: Row(
                      children: [
                        const Icon(Icons.groups, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            team.name,
                            style: const TextStyle(fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '${team.members.length} membres',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ))
              .toList(),
          onChanged: onTeamChanged,
        ),
      ),
    );
  }

  Widget _buildTimeFilterChip(TimeRangeFilter filter, String label) {
    final isSelected = timeFilter == filter;
    return InkWell(
      onTap: () => onTimeFilterChanged(filter),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor : Colors.grey[100],
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? Colors.white : Colors.grey[700],
          ),
        ),
      ),
    );
  }

  Widget _buildPeriodNavigator() {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: onPreviousPeriod,
          iconSize: 18,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        ),
        Text(
          periodLabel,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: canGoNext ? onNextPeriod : null,
          iconSize: 18,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        ),
      ],
    );
  }
}
