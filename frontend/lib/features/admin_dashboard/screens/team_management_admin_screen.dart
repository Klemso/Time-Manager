import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/team.dart';
import '../../../core/models/models.dart';
import '../../kpi/widgets/team_chart.dart'; 
import '../../kpi/utils/kpi_utils.dart';
import '../../../core/widgets/period_filter_bar.dart';
import '../bloc/admin_dashboard_bloc.dart';
import '../bloc/admin_dashboard_event.dart';
import '../bloc/admin_dashboard_state.dart';
import '../widgets/shared/admin_stats_card.dart';
import '../widgets/shared/admin_info_card.dart';
import '../widgets/shared/team_members_list.dart';
import '../widgets/dialogs/team_dialogs.dart';

class TeamManagementAdminScreen extends StatefulWidget {
  const TeamManagementAdminScreen({Key? key}) : super(key: key);

  @override
  State<TeamManagementAdminScreen> createState() => _TeamManagementAdminScreenState();
}

class _TeamManagementAdminScreenState extends State<TeamManagementAdminScreen> {
  List<Team> _cachedTeams = [];
  List<User> _cachedUsers = [];
  Map<String, dynamic>? _cachedKpiData;
  Map<String, bool> _cachedMembersStatus = {};
  String? _selectedTeamId;
  bool _isLoadingKpi = false;

  TimeRangeFilter _timeFilter = TimeRangeFilter.month;
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _currentNavigationDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    context.read<AdminDashboardBloc>().add(const LoadAllTeams());
    context.read<AdminDashboardBloc>().add(const LoadAllUsers());
  }

  void _onTeamChanged(String? teamId) {
    if (teamId != null && teamId != _selectedTeamId) {
      setState(() {
        _selectedTeamId = teamId;
        _isLoadingKpi = true;
        _cachedKpiData = null;
      });
      _loadKpiForTeam();
    }
  }

  void _loadKpiForTeam() {
    if (_selectedTeamId == null) return;

    final period = _timeFilter == TimeRangeFilter.week ? 'week' : 'month';

    context.read<AdminDashboardBloc>().add(
          LoadTeamKpi(
            teamId: _selectedTeamId,
            period: period,
            startDate: _startDate,
          ),
        );
  }

  void _onTimeFilterChanged(TimeRangeFilter filter) {
    setState(() {
      _timeFilter = filter;
      _currentNavigationDate = DateTime.now();
      final now = DateTime.now();

      switch (filter) {
        case TimeRangeFilter.day:
          _startDate = now.subtract(const Duration(days: 1));
          break;
        case TimeRangeFilter.week:
          _startDate = now.subtract(const Duration(days: 7));
          break;
        case TimeRangeFilter.month:
          _startDate = DateTime(now.year, now.month - 1, now.day);
          break;
        case TimeRangeFilter.year:
          _startDate = DateTime(now.year - 1, now.month, now.day);
          break;
      }

      _isLoadingKpi = true;
      _cachedKpiData = null;
    });

    _loadKpiForTeam();
  }

  void _previousPeriod() {
    setState(() {
      if (_timeFilter == TimeRangeFilter.day) {
        _currentNavigationDate =
            _currentNavigationDate.subtract(const Duration(days: 1));
        _startDate = _currentNavigationDate;
      } else if (_timeFilter == TimeRangeFilter.week) {
        _currentNavigationDate =
            _currentNavigationDate.subtract(const Duration(days: 7));
        _startDate = _currentNavigationDate.subtract(const Duration(days: 7));
      } else if (_timeFilter == TimeRangeFilter.month) {
        _currentNavigationDate = DateTime(
            _currentNavigationDate.year, _currentNavigationDate.month - 1);
        _startDate = DateTime(_currentNavigationDate.year,
            _currentNavigationDate.month - 1, _currentNavigationDate.day);
      } else if (_timeFilter == TimeRangeFilter.year) {
        _currentNavigationDate = DateTime(_currentNavigationDate.year - 1);
        _startDate = DateTime(_currentNavigationDate.year - 1,
            _currentNavigationDate.month, _currentNavigationDate.day);
      }
      _isLoadingKpi = true;
      _cachedKpiData = null;
    });
    _loadKpiForTeam();
  }

  void _nextPeriod() {
    setState(() {
      if (_timeFilter == TimeRangeFilter.day) {
        _currentNavigationDate =
            _currentNavigationDate.add(const Duration(days: 1));
        _startDate = _currentNavigationDate;
      } else if (_timeFilter == TimeRangeFilter.week) {
        _currentNavigationDate =
            _currentNavigationDate.add(const Duration(days: 7));
        _startDate = _currentNavigationDate.subtract(const Duration(days: 7));
      } else if (_timeFilter == TimeRangeFilter.month) {
        _currentNavigationDate = DateTime(
            _currentNavigationDate.year, _currentNavigationDate.month + 1);
        _startDate = DateTime(_currentNavigationDate.year,
            _currentNavigationDate.month - 1, _currentNavigationDate.day);
      } else if (_timeFilter == TimeRangeFilter.year) {
        _currentNavigationDate = DateTime(_currentNavigationDate.year + 1);
        _startDate = DateTime(_currentNavigationDate.year - 1,
            _currentNavigationDate.month, _currentNavigationDate.day);
      }
      _isLoadingKpi = true;
      _cachedKpiData = null;
    });
    _loadKpiForTeam();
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

  Map<String, bool> _getMembersStatusMap() {
    return _cachedMembersStatus;
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AdminDashboardBloc, AdminDashboardState>(
      listener: (context, state) {
        if (state is TeamsLoaded) {
          setState(() {
            final uniqueTeamsMap = <String, Team>{};
            for (var team in state.teams) {
              uniqueTeamsMap[team.id] = team;
            }
            _cachedTeams = uniqueTeamsMap.values.toList();

            if (_selectedTeamId != null &&
                !_cachedTeams.any((t) => t.id == _selectedTeamId)) {
              _selectedTeamId = _cachedTeams.isNotEmpty ? _cachedTeams.first.id : null;
              _cachedKpiData = null; 
            }

            if (_selectedTeamId == null && _cachedTeams.isNotEmpty) {
              _selectedTeamId = _cachedTeams.first.id;
              _loadKpiForTeam();
            }
          });
        } else if (state is TeamKpiLoaded) {
          setState(() {
            _cachedKpiData = state.kpiData;
            _cachedMembersStatus = state.membersStatus; 
            _isLoadingKpi = false;
          });
        } else if (state is UsersLoaded) {
          setState(() {
            _cachedUsers = state.users;
          });
        } else if (state is TeamCreated) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppTheme.successColor,
            ),
          );
          context.read<AdminDashboardBloc>().add(const LoadAllTeams());
        } else if (state is TeamUpdated) {
          FocusScope.of(context).unfocus();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppTheme.successColor,
            ),
          );
          
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) {
              _loadKpiForTeam();
            }
          });
        } else if (state is TeamDeleted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppTheme.successColor,
            ),
          );
          
          context.read<AdminDashboardBloc>().add(const LoadAllTeams());
          
          setState(() {
            _selectedTeamId = null;
            _cachedKpiData = null;
            _isLoadingKpi = true;
          });
        
        } else if (state is TeamMemberOperationSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppTheme.successColor,
            ),
          );
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) {
              _loadKpiForTeam();
            }
          });

        } else if (state is AdminDashboardError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      },
      builder: (context, state) {
        if (state is AdminDashboardLoading && _cachedTeams.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (_cachedTeams.isEmpty) {
          return _buildEmptyState();
        }

        final selectedTeam = _cachedTeams.firstWhere(
          (t) => t.id == _selectedTeamId,
          orElse: () => _cachedTeams.first,
        );

        final stats = _calculateTeamStats(selectedTeam);
        final chartData = _prepareChartData(selectedTeam);

        final filterBar = PeriodFilterBar(
          teams: _cachedTeams,
          selectedTeamId: _selectedTeamId,
          onTeamChanged: _onTeamChanged,
          timeFilter: _timeFilter,
          onTimeFilterChanged: _onTimeFilterChanged,
          periodLabel: _getPeriodLabel(),
          canGoNext: _canGoNext(),
          onPreviousPeriod: _previousPeriod,
          onNextPeriod: _nextPeriod,
          onRefresh: () {
            setState(() => _isLoadingKpi = true);
            context.read<AdminDashboardBloc>().add(const LoadAllTeams());
            _loadKpiForTeam();
          },
        );

        return _buildContent(selectedTeam, stats, chartData, filterBar);
      },
    );
  }

  Widget _buildContent(
    Team team, 
    Map<String, String> stats, 
    List<Map<String, dynamic>> chartData,
    Widget filterBar,
  ) {
    final membersStatus = _getMembersStatusMap();

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 1200;

    final header = _buildTeamHeader(team);

    if (isMobile) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          filterBar,
          const SizedBox(height: 16),
          header,
          const SizedBox(height: 16),
          if (_isLoadingKpi)
            const Center(child: CircularProgressIndicator())
          else ...[
            AdminStatsCard(
              title: 'Statistiques de l\'équipe',
              stats: stats,
            ),
            const SizedBox(height: 16),
            _buildWorkHoursChart(chartData),
            const SizedBox(height: 16),
            TeamMembersList(
              team: team,
              membersOnlineStatus: membersStatus,
              onAddMembers: () => TeamDialogs.showAddMembersDialog(
                  context, team, _cachedUsers, _cachedTeams),
              onRemoveMember: (t, member) =>
                  TeamDialogs.showConfirmRemoveMember(context, t, member),
              getColorForRole: _getRoleColor,
            ),
          ]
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
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 2,
                          child: header,
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          flex: 1,
                          child: _isLoadingKpi 
                            ? const Center(child: CircularProgressIndicator())
                            : AdminStatsCard(
                              title: 'Statistiques',
                              stats: stats,
                            ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (_isLoadingKpi)
                      const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()))
                  else ...[
                    _buildWorkHoursChart(chartData),
                    const SizedBox(height: 24),
                    TeamMembersList(
                      team: team,
                      membersOnlineStatus: membersStatus,
                      onAddMembers: () => TeamDialogs.showAddMembersDialog(context, team, _cachedUsers, _cachedTeams),
                      onRemoveMember: (t, member) => TeamDialogs.showConfirmRemoveMember(context, t, member),
                      getColorForRole: _getRoleColor,
                    ),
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

  Widget _buildWorkHoursChart(List<Map<String, dynamic>> chartData) {
    if (chartData.isEmpty) {
      return Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Icon(Icons.show_chart, size: 48, color: Colors.grey[300]),
              const SizedBox(height: 8),
              Text(
                'Aucune donnée pour cette période',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      );
    }

    final hours = chartData.map((data) => data['hours'] as double).toList();
    final names = chartData.map((data) => data['label'] as String).toList();

    return TeamChart(
      weeklyHours: hours,
      memberNames: names,
      period: _timeFilter == TimeRangeFilter.month ? 'month' : 'week',
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.groups_outlined, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Aucune équipe pour le moment',
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Color _getRoleColor(UserRole role, {bool isSuperuser = false}) {
    if (isSuperuser) {
      return AppTheme.errorColor;
    }
    switch (role) {
      case UserRole.admin:
        return AppTheme.chartOrange;
      case UserRole.manager:
        return AppTheme.primaryColor;
      case UserRole.employee:
        return AppTheme.secondaryColor;
    }
  }

  Map<String, String> _calculateTeamStats(Team team) {
    if (_cachedKpiData == null || team.members.isEmpty) {
      return {
        'Membres actifs': '0',
        'Heures totales': '0h 00',
        'Moyenne/membre': '0h 00',
        'Productivité': '-',
      };
    }

    final kpi = (_cachedKpiData!['kpi'] as Map<String, dynamic>?) ?? _cachedKpiData!;

    if (kpi.isEmpty) {
      return {
        'Membres actifs': '0 / ${team.members.length}',
        'Heures totales': '0h 00',
        'Moyenne/membre': '0h 00',
        'Productivité': '-',
      };
    }

    final membersCount = team.members.length;
    
    final activeClockedMembers = team.members.where((m) => _cachedMembersStatus[m.user.id] == true).length;

    double totalHoursFromMembers = 0.0;
    final members = (kpi['members'] as List<dynamic>?);

    if (members != null && members.isNotEmpty) {
      for (var member in members) {
        final memberData = member as Map<String, dynamic>;
        final memberHours =
            (memberData['total_hours'] as num?)?.toDouble() ?? 0.0;
        totalHoursFromMembers += memberHours;
      }
    }

    final hoursStr = formatDuration(totalHoursFromMembers);
    final avgStr = _calculateAveragePerMember(kpi, membersCount, totalHoursFromMembers);

    return {
      'Heures totales': hoursStr,
      'Moyenne/membre': avgStr,
      'Productivité':
          _calculateProductivity(totalHoursFromMembers, membersCount),
    };
  }

  String _calculateProductivity(double totalHours, int memberCount) {
    if (memberCount == 0) return '-';

    final avgHoursPerMember = totalHours / memberCount;
    final expectedHours = _timeFilter == TimeRangeFilter.week
        ? 35.0
        : _timeFilter == TimeRangeFilter.month
            ? 140.0
            : 1680.0;

    final productivityPercent =
        (avgHoursPerMember / expectedHours * 100).clamp(0.0, 200.0);

    return '${productivityPercent.toStringAsFixed(0)}%';
  }

  String _calculateAveragePerMember(
      Map<String, dynamic> kpi, int membersCount, double totalHours) {
    if (membersCount == 0) return '0h 00';

    final members = (kpi['members'] as List<dynamic>?);
    if (members != null && members.isNotEmpty) {
      double totalMembersHours = 0.0;
      for (var member in members) {
        final memberData = member as Map<String, dynamic>;
        final memberHours =
            (memberData['total_hours'] as num?)?.toDouble() ?? 0.0;
        totalMembersHours += memberHours;
      }
      final correctAvgHours = totalMembersHours / membersCount;
      return formatDuration(correctAvgHours);
    }

    final avgHours = totalHours / membersCount;
    return formatDuration(avgHours);
  }

  List<Map<String, dynamic>> _prepareChartData(Team team) {
    if (_cachedKpiData == null || team.members.isEmpty) return [];

    final kpi =
        (_cachedKpiData!['kpi'] as Map<String, dynamic>?) ?? _cachedKpiData!;

    if (kpi.isEmpty) return [];

    final members = (kpi['members'] as List<dynamic>?);

    if (members == null || members.isEmpty) {
      final chartData = <Map<String, dynamic>>[];
      for (var member in team.members) {
        chartData.add({
          'label': member.user.fullName,
          'hours': 0.0,
        });
      }
      return chartData;
    }

    final chartData = <Map<String, dynamic>>[];

    for (var member in members) {
      final memberData = member as Map<String, dynamic>;
      final userName = (memberData['first_name'] ?? '') +
          ' ' +
          (memberData['last_name'] ?? '');
      final totalHours = (memberData['total_hours'] as num?)?.toDouble() ?? 0.0;

      chartData.add({
        'label': userName.trim().isEmpty
            ? (memberData['username'] ?? 'Inconnu')
            : userName.trim(),
        'hours': totalHours,
      });
    }

    chartData
        .sort((a, b) => (b['hours'] as double).compareTo(a['hours'] as double));

    if (chartData.length > 10) {
      return chartData.sublist(0, 10);
    }

    return chartData;
  }

  Widget _buildTeamHeader(Team team) {
    final manager = team.manager;
    
    final infoWidgets = <String, Widget>{
      'Manager': manager != null 
        ? Text(
            manager.fullName,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          )
        : const Text('Aucun manager', style: TextStyle(color: Colors.grey)),
      
      'Effectif': Text(
        '${team.members.length} membre${team.members.length > 1 ? 's' : ''}',
        style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
      ),
    };

    if (team.description.isNotEmpty) {
      infoWidgets['Description'] = ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Text(
          team.description,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14, height: 1.3),
        ),
      );
    }

    return AdminInfoCard(
      key: ValueKey('${team.id}_${team.manager?.id ?? "no_manager"}'),
      title: team.name,
      subtitle: 'Équipe opérationnelle',
      leading: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.groups_outlined,
          size: 32,
          color: AppTheme.primaryColor,
        ),
      ),
      infos: infoWidgets,
      onEdit: () => TeamDialogs.showEditTeamDialog(context, team, _cachedTeams),
      onDelete: () => TeamDialogs.showConfirmDeleteTeam(context, team),
      onAddMembers: () => TeamDialogs.showAddMembersDialog(
          context, team, _cachedUsers, _cachedTeams),
    );
  }
}