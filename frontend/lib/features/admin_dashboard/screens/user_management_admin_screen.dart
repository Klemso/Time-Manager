import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../../core/models/user.dart';
import '../../../core/models/team.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/hour_calculator.dart';
import '../../../core/widgets/common_line_chart.dart';
import '../../../core/widgets/stats_card.dart';
import '../../../core/widgets/period_filter_bar.dart';
import '../../../core/widgets/clock_history_list.dart';
import '../../../core/widgets/professional_card.dart';
import '../../../core/widgets/standard_clock_card.dart';
import '../../../core/widgets/app_pagination.dart';
import '../../../core/models/models.dart';
import '../../kpi/utils/kpi_utils.dart';
import '../bloc/admin_dashboard_bloc.dart';
import '../bloc/admin_dashboard_event.dart';
import '../bloc/admin_dashboard_state.dart';
import '../widgets/dialogs/create_clock_dialog.dart';
import '../widgets/dialogs/edit_user_dialog.dart';
import '../widgets/dialogs/edit_clock_dialog.dart';
import '../widgets/dialogs/confirm_delete_dialog.dart';
import '../widgets/shared/admin_stats_card.dart';
import '../widgets/shared/admin_info_card.dart';

class UserManagementAdminScreen extends StatefulWidget {
  const UserManagementAdminScreen({Key? key}) : super(key: key);

  @override
  State<UserManagementAdminScreen> createState() =>
      _UserManagementAdminScreenState();
}

class _UserManagementAdminScreenState extends State<UserManagementAdminScreen> {
  List<User> _cachedUsers = [];
  List<Team> _cachedTeams = [];
  List<ClockEntry> _cachedClocks = [];
  String? _selectedUserId;
  bool _isLoadingClocks = false;

  TimeRangeFilter _timeFilter = TimeRangeFilter.week;
  late DateTime _startDate;
  late DateTime _endDate;

  void _initializeDateRange() {
    final now = DateTime.now();
    _startDate = now.subtract(Duration(days: now.weekday - 1));
    _endDate = now;
  }

  DateTime _currentNavigationDate = DateTime.now();

  int _currentPage = 0;
  int _pageSize = 10;

  @override
  void initState() {
    super.initState();
    _initializeDateRange();
    context.read<AdminDashboardBloc>().add(const LoadAllUsers());
    context.read<AdminDashboardBloc>().add(const LoadAllTeams());
  }

  void _onUserChanged(String? userId) {
    if (userId != null && userId != _selectedUserId) {
      setState(() {
        _selectedUserId = userId;
        _isLoadingClocks = true;
        _cachedClocks = [];
      });
      _loadClockEntriesForCurrentFilter();
    }
  }

  void _loadClockEntriesForCurrentFilter() {
    if (_selectedUserId == null) return;

    final daysDifference = _endDate.difference(_startDate).inDays;

    final adaptivePageSize = (daysDifference * 5).clamp(20, 200);

    context.read<AdminDashboardBloc>().add(
          LoadAllClockEntries(
            userId: _selectedUserId!,
            startDate: _startDate,
            endDate: _endDate,
            pageSize: adaptivePageSize,
          ),
        );
  }

  void _onTimeFilterChanged(TimeRangeFilter filter) {
    setState(() {
      _timeFilter = filter;
      _currentNavigationDate = DateTime.now();
      _currentPage = 0;
      final now = DateTime.now();

      switch (filter) {
        case TimeRangeFilter.day:
          _startDate = DateTime(now.year, now.month, now.day);
          _endDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
          break;
        case TimeRangeFilter.week:
          _startDate = now.subtract(Duration(days: now.weekday - 1));
          _endDate = now;
          break;
        case TimeRangeFilter.month:
          _startDate = DateTime(now.year, now.month, 1);
          _endDate = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
          break;
        case TimeRangeFilter.year:
          _startDate = DateTime(now.year, 1, 1);
          _endDate = DateTime(now.year, 12, 31, 23, 59, 59);
          break;
      }

      _isLoadingClocks = true;
      _cachedClocks = [];
    });

    _loadClockEntriesForCurrentFilter();
  }

  void _previousPeriod() {
    setState(() {
      _currentPage = 0;
      if (_timeFilter == TimeRangeFilter.day) {
        _currentNavigationDate =
            _currentNavigationDate.subtract(const Duration(days: 1));
        _startDate = DateTime(_currentNavigationDate.year,
            _currentNavigationDate.month, _currentNavigationDate.day);
        _endDate = DateTime(
            _currentNavigationDate.year,
            _currentNavigationDate.month,
            _currentNavigationDate.day,
            23,
            59,
            59);
      } else if (_timeFilter == TimeRangeFilter.week) {
        _currentNavigationDate =
            _currentNavigationDate.subtract(const Duration(days: 7));
        _startDate = _currentNavigationDate
            .subtract(Duration(days: _currentNavigationDate.weekday - 1));
        _endDate = _startDate.add(const Duration(days: 6));
      } else if (_timeFilter == TimeRangeFilter.month) {
        _currentNavigationDate = DateTime(
            _currentNavigationDate.year, _currentNavigationDate.month - 1);
        _startDate = DateTime(
            _currentNavigationDate.year, _currentNavigationDate.month, 1);
        _endDate = DateTime(_currentNavigationDate.year,
            _currentNavigationDate.month + 1, 0, 23, 59, 59);
      } else if (_timeFilter == TimeRangeFilter.year) {
        _currentNavigationDate = DateTime(_currentNavigationDate.year - 1);
        _startDate = DateTime(_currentNavigationDate.year, 1, 1);
        _endDate = DateTime(_currentNavigationDate.year, 12, 31, 23, 59, 59);
      }
      _isLoadingClocks = true;
      _cachedClocks = [];
    });
    _loadClockEntriesForCurrentFilter();
  }

  void _nextPeriod() {
    setState(() {
      _currentPage = 0;
      if (_timeFilter == TimeRangeFilter.day) {
        _currentNavigationDate =
            _currentNavigationDate.add(const Duration(days: 1));
        _startDate = DateTime(_currentNavigationDate.year,
            _currentNavigationDate.month, _currentNavigationDate.day);
        _endDate = DateTime(
            _currentNavigationDate.year,
            _currentNavigationDate.month,
            _currentNavigationDate.day,
            23,
            59,
            59);
      } else if (_timeFilter == TimeRangeFilter.week) {
        _currentNavigationDate =
            _currentNavigationDate.add(const Duration(days: 7));
        _startDate = _currentNavigationDate
            .subtract(Duration(days: _currentNavigationDate.weekday - 1));
        _endDate = _startDate.add(const Duration(days: 6));
      } else if (_timeFilter == TimeRangeFilter.month) {
        _currentNavigationDate = DateTime(
            _currentNavigationDate.year, _currentNavigationDate.month + 1);
        _startDate = DateTime(
            _currentNavigationDate.year, _currentNavigationDate.month, 1);
        _endDate = DateTime(_currentNavigationDate.year,
            _currentNavigationDate.month + 1, 0, 23, 59, 59);
      } else if (_timeFilter == TimeRangeFilter.year) {
        _currentNavigationDate = DateTime(_currentNavigationDate.year + 1);
        _startDate = DateTime(_currentNavigationDate.year, 1, 1);
        _endDate = DateTime(_currentNavigationDate.year, 12, 31, 23, 59, 59);
      }
      _isLoadingClocks = true;
      _cachedClocks = [];
    });
    _loadClockEntriesForCurrentFilter();
  }

  bool _canGoNext() {
    return _currentNavigationDate.isBefore(DateTime.now());
  }

  String _getPeriodLabel() {
    if (_timeFilter == TimeRangeFilter.week) {
      final weekStart = _currentNavigationDate
          .subtract(Duration(days: _currentNavigationDate.weekday - 1));
      final weekEnd = weekStart.add(const Duration(days: 6));
      return '${DateFormat('dd MMM').format(weekStart)} - ${DateFormat('dd MMM').format(weekEnd)}';
    } else if (_timeFilter == TimeRangeFilter.month) {
      return DateFormat('MMMM yyyy', 'fr_FR').format(_currentNavigationDate);
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AdminDashboardBloc, AdminDashboardState>(
      listener: (context, state) {
        if (state is UsersLoaded) {
          setState(() {
            final uniqueUsersMap = <String, User>{};
            for (var user in state.users) {
              uniqueUsersMap[user.id] = user;
            }
            _cachedUsers = uniqueUsersMap.values.toList();

            if (_selectedUserId != null &&
                !_cachedUsers.any((u) => u.id == _selectedUserId)) {
              _selectedUserId =
                  _cachedUsers.isNotEmpty ? _cachedUsers.first.id : null;
            }

            if (_selectedUserId == null && _cachedUsers.isNotEmpty) {
              _selectedUserId = _cachedUsers.first.id;
              _loadClockEntriesForCurrentFilter();
            }
          });
        } else if (state is ClockEntriesLoaded) {
          setState(() {
            _cachedClocks = state.entries;
            _isLoadingClocks = false;
          });
        } else if (state is TeamsLoaded) {
          setState(() {
            _cachedTeams = state.teams;
          });
        } else if (state is AdminDashboardError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        } else if (state is UserUpdated) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Utilisateur modifié avec succès'),
              backgroundColor: AppTheme.successColor,
            ),
          );
          setState(() {
            final userIndex =
                _cachedUsers.indexWhere((u) => u.id == state.user.id);
            if (userIndex >= 0) {
              _cachedUsers[userIndex] = state.user;
            }
          });
        } else if (state is UserDeleted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Utilisateur supprimé définitivement'),
              backgroundColor: AppTheme.warningColor,
            ),
          );
          setState(() {
            _cachedUsers.removeWhere((u) => u.id == _selectedUserId);
            _selectedUserId =
                _cachedUsers.isNotEmpty ? _cachedUsers.first.id : null;
          });
        }
      },
      builder: (context, state) {
        if (state is AdminDashboardLoading && _cachedUsers.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (_cachedUsers.isEmpty) {
          return _buildEmptyState();
        }

        final selectedUser = _cachedUsers.firstWhere(
          (u) => u.id == _selectedUserId,
          orElse: () => _cachedUsers.first,
        );

        final stats = _calculateUserStats();
        final chartData = _prepareChartData();

        final filterBar = _buildTopBar(selectedUser);

        return _buildContent(selectedUser, stats, chartData, filterBar);
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person_off, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Aucun utilisateur',
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              context.read<AdminDashboardBloc>().add(const LoadAllUsers());
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Actualiser'),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(User user) {
    return PeriodFilterBar(
      selectedUserId: _selectedUserId,
      users: _cachedUsers,
      onUserChanged: _onUserChanged,
      timeFilter: _timeFilter,
      onTimeFilterChanged: _onTimeFilterChanged,
      onPreviousPeriod: _previousPeriod,
      onNextPeriod: _nextPeriod,
      canGoNext: _canGoNext(),
      periodLabel: _getPeriodLabel(),
      onRefresh: () {
        setState(() => _isLoadingClocks = true);
        _loadClockEntriesForCurrentFilter();
      },
    );
  }

  Widget _buildContent(
    User user,
    Map<String, String> stats,
    List<Map<String, dynamic>> chartData,
    Widget filterBar,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 1200;
    final isInactive = !user.isActive;

    if (isMobile) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          filterBar, 
          const SizedBox(height: 16),
          _buildUserInfoCard(user),
          if (!isInactive) ...[
            const SizedBox(height: 16),
            _buildQuickStatsCard(stats),
            const SizedBox(height: 16),
            _buildWorkHoursChart(chartData),
            const SizedBox(height: 16),
            _buildClockEntriesList(user),
          ],
          const SizedBox(height: 40),
        ],
      );
    } else {
      return Column(
        children: [
          filterBar,
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isInactive)
                    _buildUserInfoCard(user)
                  else
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 2,
                            child: _buildUserInfoCard(user),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            flex: 1,
                            child: _buildQuickStatsCard(stats),
                          ),
                        ],
                      ),
                    ),
                  if (!isInactive) ...[
                    const SizedBox(height: 24),
                    _buildWorkHoursChart(chartData),
                    const SizedBox(height: 24),
                    _buildClockEntriesList(user),
                  ],
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      );
    }
  }

  Widget _buildUserInfoCard(User user) {
    final userTeam = _findUserTeam(user.id);
    
    // Définir si l'utilisateur est inactif pour adapter les couleurs
    final isInactive = !user.isActive;
    final roleColor = isInactive 
        ? Colors.grey 
        : _getRoleColor(user.role, isSuperuser: user.isSuperuser);

    final infoWidgets = <String, Widget>{
      'Email': Text(
        user.email,
        style: TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 14,
          color: isInactive ? Colors.grey : Colors.black87,
          decoration: isInactive ? TextDecoration.lineThrough : null,
        ),
      ),
      'Téléphone': Text(
        user.phone.isEmpty ? '-' : user.phone,
        style: TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 14,
          color: isInactive ? Colors.grey : Colors.black87,
        ),
      ),
    };

    // Ajouter un indicateur de STATUT clair
    infoWidgets['Statut Compte'] = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isInactive ? AppTheme.errorColor.withOpacity(0.1) : AppTheme.successColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: isInactive ? AppTheme.errorColor.withOpacity(0.3) : AppTheme.successColor.withOpacity(0.3)
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isInactive ? Icons.block : Icons.check_circle, 
            size: 14, 
            color: isInactive ? AppTheme.errorColor : AppTheme.successColor
          ),
          const SizedBox(width: 6),
          Text(
            isInactive ? 'DÉSACTIVÉ' : 'ACTIF',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: isInactive ? AppTheme.errorColor : AppTheme.successColor,
            ),
          ),
        ],
      ),
    );

    if (user.dateJoined != null) {
      infoWidgets['Inscrit le'] = Text(
        DateFormat('dd/MM/yyyy').format(user.dateJoined!),
        style: TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 14,
          color: isInactive ? Colors.grey : Colors.black87,
        ),
      );
    }

    infoWidgets.addAll({
      'Rôle': Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (user.isSuperuser) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isInactive ? Colors.grey.withOpacity(0.1) : AppTheme.purple.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                'SUPERUSER',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isInactive ? Colors.grey : AppTheme.purple,
                ),
              ),
            ),
            const SizedBox(height: 4),
          ],
          
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: roleColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              user.role.displayName.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: roleColor,
              ),
            ),
          ),
        ],
      ),
      'Équipe': Text(
        userTeam?.name ?? 'Aucune',
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
          color: userTeam != null ? (isInactive ? Colors.grey : Colors.black87) : Colors.grey,
        ),
      ),
    });

    return AdminInfoCard(
      title: '${user.firstName} ${user.lastName}',
      subtitle: isInactive 
          ? 'Compte désactivé' 
          : (user.isSuperuser ? 'Super administrateur' : user.role.displayName),
      leading: CircleAvatar(
        radius: 28,
        backgroundColor: roleColor.withOpacity(0.2),
        child: Text(
          '${(user.firstName.isNotEmpty ? user.firstName[0] : '?')}${(user.lastName.isNotEmpty ? user.lastName[0] : '?')}'
              .toUpperCase(),
          style: TextStyle(
            color: roleColor,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      infos: infoWidgets,
      onEdit: isInactive ? null : () => _showEditUserDialog(user),
      moreActions: [
        PopupMenuItem(
          value: 'toggle_active',
          child: ListTile(
            leading: Icon(
              user.isActive ? Icons.block : Icons.settings_backup_restore,
              size: 20,
              color: user.isActive ? AppTheme.errorColor : AppTheme.successColor,
            ),
            title: Text(user.isActive ? 'Désactiver' : 'Réactiver'),
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
        ),
      ],
      onMoreActionSelected: (value) {
        if (value == 'toggle_active') _toggleUserActive(user);
      },
    );
  }

  Widget _buildQuickStatsCard(Map<String, String> stats) {
    return AdminStatsCard(
      title: 'Statistiques',
      stats: stats,
    );
  }

  Widget _buildWorkHoursChart(List<Map<String, dynamic>> chartData) {
    final spots = chartData.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value['hours'] as double);
    }).toList();

    final bottomTitles =
        chartData.map((data) => data['label'] as String).toList();

    return CommonLineChart(
      title: 'Évolution des heures',
      spots: spots,
      bottomTitles: bottomTitles,
    );
  }

  Widget _buildClockEntriesList(User user) {
    final entries = _cachedClocks;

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
            ElevatedButton.icon(
              onPressed: () => _showCreateClockDialog(user),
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
              onEdit: () => _showEditClockDialog(entry),
              onDelete: () => _confirmDeleteClock(entry),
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

  void _showEditUserDialog(User user) {
    showDialog(
      context: context,
      builder: (context) => EditUserDialog(
        user: user,
        teams: _cachedTeams,
      ),
    );
  }

  void _toggleUserActive(User user) {
    context.read<AdminDashboardBloc>().add(
          UpdateUser(
            userId: user.id,
            firstName: user.firstName,
            lastName: user.lastName,
            email: user.email,
            phone: user.phone,
            role: user.role,
            isActive: !user.isActive,
          ),
        );
  }

  void _confirmDeleteUser(User user) {
    ConfirmDeleteDialog.showDeleteUser(context, user);
  }

  void _showEditClockDialog(ClockEntry clock) {
    showDialog(
      context: context,
      builder: (context) => EditClockDialog(clock: clock),
    );
  }

  void _showCreateClockDialog(User user) {
    showDialog(
      context: context,
      builder: (context) => CreateClockDialog(user: user),
    );
  }

  void _confirmDeleteClock(ClockEntry clock) {
    final dateLabel =
        DateFormat('dd/MM/yyyy à HH:mm').format(clock.timestamp.toLocal());
    ConfirmDeleteDialog.showDeleteClock(context, clock.id, dateLabel);
  }

  Color _getRoleColor(UserRole role, {bool isSuperuser = false}) {
    if (isSuperuser) return AppTheme.purple;
    switch (role) {
      case UserRole.admin:
        return AppTheme.chartOrange;
      case UserRole.manager:
        return AppTheme.primaryColor;
      case UserRole.employee:
        return AppTheme.successColor;
    }
    return AppTheme.successColor;
  }

  Team? _findUserTeam(String userId) {
    for (var team in _cachedTeams) {
      if (team.members.any((m) => m.user.id == userId)) {
        return team;
      }
    }
    return null;
  }

  Map<String, String> _calculateUserStats() {
    final rawStats = HourCalculator.calculateStats(_cachedClocks);
    final formattedStats = HourCalculator.formatStats(rawStats);

    final totalHours = rawStats['Heures Total'] as double? ?? 0.0;
    final productivity = _calculateUserProductivity(totalHours);

    return {
      'Jour pointé': formattedStats['Jours travaillés'] ?? '0',
      'Heures totales': formatDuration(totalHours),
      'Moyenne/jour': formatDuration(_getAverageHoursPerDay()),
      'Taux de présence': productivity,
    };
  }

  double _getAverageHoursPerDay() {
    if (_cachedClocks.isEmpty) return 0.0;
    
    final rawStats = HourCalculator.calculateStats(_cachedClocks);
    final totalHours = rawStats['Heures Total'] as double? ?? 0.0;
    final dayCount = rawStats['Jours'] as int? ?? 1;
    
    return dayCount > 0 ? totalHours / dayCount : 0.0;
  }

  String _calculateUserProductivity(double totalHours) {
    String periodKey = 'week';
    if (_timeFilter == TimeRangeFilter.day) periodKey = 'day';
    if (_timeFilter == TimeRangeFilter.month) periodKey = 'month';
    if (_timeFilter == TimeRangeFilter.year) periodKey = 'year';

    return HourCalculator.calculateProductivityRate(totalHours, periodKey);
  }

  List<Map<String, dynamic>> _prepareChartData() {
    if (_cachedUsers.isEmpty) return [];

    final groupByMonth = _timeFilter == TimeRangeFilter.year;
    final groupedHours = HourCalculator.calculateGroupedHours(
      _cachedClocks,
      groupByMonth: groupByMonth,
    );

    final chartData = <Map<String, dynamic>>[];

    DateTime current = groupByMonth
        ? DateTime(_startDate.year, _startDate.month, 1)
        : DateTime(_startDate.year, _startDate.month, _startDate.day);

    final end = _endDate;

    bool isAfterEnd(DateTime date) {
      if (groupByMonth) {
        return date.year > end.year ||
            (date.year == end.year && date.month > end.month);
      }
      return date.year > end.year ||
          (date.year == end.year && date.month > end.month) ||
          (date.year == end.year &&
              date.month == end.month &&
              date.day > end.day);
    }

    while (!isAfterEnd(current)) {
      double hours = 0.0;

      final match = groupedHours.keys.firstWhere(
        (k) => groupByMonth
            ? (k.year == current.year && k.month == current.month)
            : (k.year == current.year &&
                k.month == current.month &&
                k.day == current.day),
        orElse: () => DateTime(0),
      );

      if (match.year != 0) {
        hours = groupedHours[match]!;
      }

      final label = groupByMonth
          ? DateFormat('MMM').format(current)
          : DateFormat('dd/MM').format(current);

      chartData.add({
        'label': label,
        'hours': hours,
      });

      if (groupByMonth) {
        current = DateTime(current.year, current.month + 1, 1);
      } else {
        current = current.add(const Duration(days: 1));
      }
    }

    return chartData;
  }
}