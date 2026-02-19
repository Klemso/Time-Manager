import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../models/user.dart';
import '../models/team.dart';
import '../theme/app_theme.dart';
import '../widgets/common_line_chart.dart';
import '../widgets/standard_clock_card.dart';
import '../widgets/app_pagination.dart';
import '../../features/time_clock/domain/entities/clock_entry.dart';
import '../../features/admin_dashboard/widgets/shared/admin_stats_card.dart';
import '../../features/admin_dashboard/widgets/shared/admin_info_card.dart';
import 'percentage_gauge.dart';

class UserPerformanceDashboard extends StatefulWidget {
  final User user;
  final Team? team;
  final Map<String, String> stats;
  final double? latenessRate;
  final List<Map<String, dynamic>> chartData;
  final List<ClockEntry> clockEntries;
  final bool isLoading;
  final Function(ClockEntry)? onEditClock;
  final Function(ClockEntry)? onDeleteClock;
  final Function()? onAddClock;
  final VoidCallback? onRemoveFromTeam;
  final bool readOnly;
  final Widget? headerWidget;

  const UserPerformanceDashboard({
    Key? key,
    required this.user,
    this.team,
    required this.stats,
    this.latenessRate,
    required this.chartData,
    required this.clockEntries,
    this.isLoading = false,
    this.onEditClock,
    this.onDeleteClock,
    this.onAddClock,
    this.onRemoveFromTeam,
    this.readOnly = false,
    this.headerWidget,
  }) : super(key: key);

  @override
  State<UserPerformanceDashboard> createState() =>
      _UserPerformanceDashboardState();
}

class _UserPerformanceDashboardState extends State<UserPerformanceDashboard> {
  int _currentPage = 0;
  int _pageSize = 10;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 1200;

    if (widget.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return isMobile ? _buildMobileLayout() : _buildDesktopLayout();
  }

  Widget _buildMobileLayout() {
    return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.headerWidget != null) ...[
            widget.headerWidget!,
            const SizedBox(height: 16),
          ],
          _buildUserInfoCard(),
          const SizedBox(height: 16),
          _buildQuickStatsCard(),
          if (widget.latenessRate != null) ...[
            const SizedBox(height: 16),
            PercentageGauge(
              rate: widget.latenessRate!,
              title: 'Taux de retard',
              icon: Icons.schedule_rounded,
              isHighGood: false,
              threshold: 5.0,
            ),
          ],
          const SizedBox(height: 16),
          _buildWorkHoursChart(),
          const SizedBox(height: 16),
          _buildClockEntriesList(),
        ],
      );
  }

  Widget _buildDesktopLayout() {
    return SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 3,
                    child: _buildUserInfoCard(),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    flex: 2,
                    child: _buildQuickStatsCard(),
                  ),
                  if (widget.latenessRate != null) ...[
                    const SizedBox(width: 24),
                    Expanded(
                      flex: 1,
                      child: PercentageGauge(
                        rate: widget.latenessRate!,
                        title: 'Taux de retard',
                        icon: Icons.schedule_rounded,
                        isHighGood: false,
                        threshold: 5.0,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            _buildWorkHoursChart(),
            const SizedBox(height: 24),
            _buildClockEntriesList(),
            const SizedBox(height: 40),
          ],
        ),
      );
  }

  Widget _buildClockStatusWidget() {
    // Trouver le dernier pointage pour déterminer le statut
    ClockEntry? lastEntry;
    if (widget.clockEntries.isNotEmpty) {
      final sortedEntries = List<ClockEntry>.from(widget.clockEntries)
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      lastEntry = sortedEntries.first;
    }

    final bool isClockedIn = lastEntry?.type == ClockType.clockIn;
    final String statusText = lastEntry == null
        ? 'Aucun pointage'
        : isClockedIn
            ? 'En service'
            : 'Hors service';
    final Color statusColor = lastEntry == null
        ? Colors.grey
        : isClockedIn
            ? AppTheme.successColor
            : Colors.grey;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: statusColor,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          statusText,
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildUserInfoCard() {
    final infoWidgets = <String, Widget>{
      'Email': Text(
        widget.user.email,
        style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
      ),
      'Téléphone': Text(
        widget.user.phone.isEmpty ? '-' : widget.user.phone,
        style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
      ),
    };

    if (widget.user.dateJoined != null) {
      infoWidgets['Inscrit le'] = Text(
        DateFormat('dd/MM/yyyy').format(widget.user.dateJoined!),
        style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
      );
    }

    infoWidgets.addAll({
      'Rôle': Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: _getRoleColor(widget.user.role,
                  isSuperuser: widget.user.isSuperuser)
              .withOpacity(0.1),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          widget.user.isSuperuser
              ? 'ADMINISTRATEUR'
              : widget.user.role.displayName.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: _getRoleColor(widget.user.role,
                isSuperuser: widget.user.isSuperuser),
          ),
        ),
      ),
      'Statut': _buildClockStatusWidget(),
      'Équipe': Text(
        widget.team?.name ?? 'Aucune',
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
          color: widget.team != null ? Colors.black87 : Colors.grey,
        ),
      ),
    });

    return AdminInfoCard(
      title: '${widget.user.firstName} ${widget.user.lastName}',
      subtitle: widget.user.isSuperuser
          ? 'Super administrateur'
          : widget.user.role.displayName,
      leading: CircleAvatar(
        radius: 28,
        backgroundColor: _getRoleColor(widget.user.role,
                isSuperuser: widget.user.isSuperuser)
            .withOpacity(0.2),
        child: Text(
          '${(widget.user.firstName.isNotEmpty ? widget.user.firstName[0] : '?')}${(widget.user.lastName.isNotEmpty ? widget.user.lastName[0] : '?')}'
              .toUpperCase(),
          style: TextStyle(
            color: _getRoleColor(widget.user.role,
                isSuperuser: widget.user.isSuperuser),
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      infos: infoWidgets,
      onEdit: null,
      onDelete: null,
      moreActions: widget.onRemoveFromTeam != null
          ? [
              const PopupMenuItem(
                value: 'remove_from_team',
                child: ListTile(
                  leading: Icon(Icons.group_remove, color: Colors.red),
                  title: Text('Retirer de l\'équipe',
                      style: TextStyle(color: Colors.red)),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
              ),
            ]
          : const [],
      onMoreActionSelected: (value) {
        if (value == 'remove_from_team') {
          widget.onRemoveFromTeam?.call();
        }
      },
    );
  }

  Widget _buildQuickStatsCard() {
    return AdminStatsCard(
      title: 'Statistiques',
      stats: widget.stats,
    );
  }

  Widget _buildWorkHoursChart() {
    final spots = widget.chartData.asMap().entries.map((entry) {
      final value = entry.value['value'] ??
          entry.value['hours']; 
      return FlSpot(entry.key.toDouble(), (value as num).toDouble());
    }).toList();

    final bottomTitles =
        widget.chartData.map((data) => data['label'] as String).toList();

    return CommonLineChart(
      title: 'Évolution des heures',
      spots: spots,
      bottomTitles: bottomTitles,
    );
  }

  Widget _buildClockEntriesList() {
    final entries = widget.clockEntries;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Détail des pointages',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                ),
                Text(
                  '${entries.length} entrées',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                ),
              ],
            ),
            if (!widget.readOnly && widget.onAddClock != null)
              ElevatedButton.icon(
                onPressed: widget.onAddClock,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Ajouter'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (entries.isEmpty)
          _buildEmptyClockState()
        else
          ..._buildPagedEntries(entries),
      ],
    );
  }

  Widget _buildEmptyClockState() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppTheme.borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.event_busy, size: 48, color: Colors.grey[400]),
              const SizedBox(height: 16),
              Text(
                'Aucun pointage sur cette période',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildPagedEntries(List<ClockEntry> allEntries) {
    final total = allEntries.length;
    final totalPages = (total / _pageSize).ceil();

    if (_currentPage >= totalPages && totalPages > 0) {
      _currentPage = totalPages - 1;
    }
    if (_currentPage < 0) _currentPage = 0;

    final start = _currentPage * _pageSize;
    final end = (start + _pageSize) > total ? total : (start + _pageSize);
    final pageEntries = allEntries.sublist(start, end);

    final widgets = <Widget>[];

    widgets.addAll(pageEntries
        .map((entry) => StandardClockCard(
              entry: entry,
              onEdit: widget.readOnly
                  ? null
                  : () => widget.onEditClock?.call(entry),
              onDelete: widget.readOnly
                  ? null
                  : () => widget.onDeleteClock?.call(entry),
            ))
        .toList());

    widgets.add(const SizedBox(height: 16));

    widgets.add(
      AppPagination(
        currentPage: _currentPage,
        totalItems: total,
        pageSize: _pageSize,
        onPageChanged: (page) => setState(() => _currentPage = page),
        onPageSizeChanged: (size) => setState(() {
          _pageSize = size;
          _currentPage = 0;
        }),
      ),
    );

    return widgets;
  }

  Color _getRoleColor(UserRole role, {bool isSuperuser = false}) {
    if (isSuperuser) return Colors.purple;
    switch (role) {
      case UserRole.admin:
        return Colors.deepOrange;
      case UserRole.manager:
        return AppTheme.primaryColor;
      case UserRole.employee:
        return AppTheme.secondaryColor;
    }
  }
}
