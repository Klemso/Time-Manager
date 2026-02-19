import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/professional_card.dart';
import '../../../core/widgets/stats_card.dart';
import '../../../core/widgets/period_filter_bar.dart';
import '../../../core/widgets/common_line_chart.dart';
import '../../../core/widgets/percentage_gauge.dart';
import '../../kpi/utils/kpi_utils.dart';
import '../bloc/admin_dashboard_bloc.dart';
import '../bloc/admin_dashboard_event.dart';
import '../bloc/admin_dashboard_state.dart';

class GlobalStatsScreen extends StatefulWidget {
  const GlobalStatsScreen({super.key});

  @override
  State<GlobalStatsScreen> createState() => _GlobalStatsScreenState();
}

class _GlobalStatsScreenState extends State<GlobalStatsScreen> {
  TimeRangeFilter _timeFilter = TimeRangeFilter.month;
  late DateTime _startDate;
  late DateTime _endDate;
  DateTime _currentNavigationDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _initializeDateRange();
    _loadStats();
  }

  void _initializeDateRange() {
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, 1);
    _endDate = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
  }

  Future<void> _loadStats() async {
    context.read<AdminDashboardBloc>().add(LoadGlobalStats(
          startDate: _startDate,
          endDate: _endDate,
          period: _timeFilter == TimeRangeFilter.week ? 'week' : 'month',
        ));
  }

  void _onTimeFilterChanged(TimeRangeFilter filter) {
    setState(() {
      _timeFilter = filter;
      _currentNavigationDate = DateTime.now();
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
    });
    _loadStats();
  }

  void _previousPeriod() {
    setState(() {
      if (_timeFilter == TimeRangeFilter.week) {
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
    });
    _loadStats();
  }

  void _nextPeriod() {
    setState(() {
      if (_timeFilter == TimeRangeFilter.week) {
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
    });
    _loadStats();
  }

  bool _canGoNext() {
    if (_timeFilter == TimeRangeFilter.year) {
      return _currentNavigationDate.year < DateTime.now().year;
    }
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
    } else if (_timeFilter == TimeRangeFilter.year) {
      return DateFormat('yyyy').format(_currentNavigationDate);
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AdminDashboardBloc, AdminDashboardState>(
      listener: (context, state) {
        if (state is AdminDashboardError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppTheme.errorColor,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      },
      builder: (context, state) {
        return RefreshIndicator(
          onRefresh: _loadStats,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PeriodFilterBar(
                  timeFilter: _timeFilter,
                  onTimeFilterChanged: _onTimeFilterChanged,
                  onPreviousPeriod: _previousPeriod,
                  onNextPeriod: _nextPeriod,
                  canGoNext: _canGoNext(),
                  periodLabel: _getPeriodLabel(),
                  onRefresh: _loadStats,
                ),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (state is AdminDashboardLoading)
                        const Center(
                            child: Padding(
                          padding: EdgeInsets.all(40.0),
                          child: CircularProgressIndicator(),
                        ))
                      else if (state is AdminDashboardError)
                        Center(
                            child: Text(state.message,
                                style: const TextStyle(
                                    color: AppTheme.errorColor)))
                      else if (state is GlobalStatsLoaded) ...[
                        Text(
                          'Vue d\'ensemble',
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                              ),
                        ),
                        const SizedBox(height: 24),
                        _buildResponsiveCounts(context, state),
                        const SizedBox(height: 24),
                        _buildEvolutionChart(state),
                        const SizedBox(height: 24),
                        if (state.teamHoursDistribution.isEmpty)
                          const Center(
                              child: Text(
                                  "Aucune donnée détaillée pour cette période"))
                        else
                          _buildResponsiveDetails(context, state),
                      ]
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildResponsiveCounts(BuildContext context, GlobalStatsLoaded state) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 600) {
          return Column(
            children: [
              StatsCard(
                title: 'Total Employés',
                value: state.totalEmployees.toString(),
                icon: Icons.people_outline,
                trend: null,
                color: AppTheme.infoColor,
              ),
              const SizedBox(height: 12),
              StatsCard(
                title: 'Total Managers',
                value: state.totalManagers.toString(),
                icon: Icons.manage_accounts_outlined,
                trend: null,
                color: AppTheme.primaryColor,
              ),
              const SizedBox(height: 12),
              StatsCard(
                title: 'Utilisateurs Actifs',
                value: (state.totalEmployees + state.totalManagers).toString(),
                icon: Icons.check_circle_outline,
                trend: null,
                color: AppTheme.successColor,
              ),
            ],
          );
        } else {
          return Row(
            children: [
              Expanded(
                child: StatsCard(
                  title: 'Total Employés',
                  value: state.totalEmployees.toString(),
                  icon: Icons.people_outline,
                  trend: null,
                  color: AppTheme.infoColor,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: StatsCard(
                  title: 'Total Managers',
                  value: state.totalManagers.toString(),
                  icon: Icons.manage_accounts_outlined,
                  trend: null,
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: StatsCard(
                  title: 'Utilisateurs Actifs',
                  value:
                      (state.totalEmployees + state.totalManagers).toString(),
                  icon: Icons.check_circle_outline,
                  trend: null,
                  color: AppTheme.successColor,
                ),
              ),
            ],
          );
        }
      },
    );
  }

  Widget _buildResponsiveDetails(
      BuildContext context, GlobalStatsLoaded state) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 900) {
          return Column(
            children: [
              _buildTeamDistributionChart(state),
              const SizedBox(height: 24),
              _buildTimeStats(state),
            ],
          );
        } else {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: _buildTeamDistributionChart(state),
              ),
              const SizedBox(width: 24),
              Expanded(
                flex: 3,
                child: _buildTimeStats(state),
              ),
            ],
          );
        }
      },
    );
  }

  Widget _buildEvolutionChart(GlobalStatsLoaded state) {
    if (state.chartData.isEmpty) {
      return const SizedBox.shrink();
    }

    final spots = state.chartData.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value['hours'] as double);
    }).toList();

    final bottomTitles =
        state.chartData.map((d) => d['label'] as String).toList();

    return CommonLineChart(
      title: 'Évolution de la charge globale',
      spots: spots,
      bottomTitles: bottomTitles,
    );
  }

  Widget _buildTeamDistributionChart(GlobalStatsLoaded state) {
    final data = state.teamHoursDistribution.entries.map((e) {
      final index = state.teamHoursDistribution.keys.toList().indexOf(e.key);
      final color = [
        AppTheme.infoColor,
        AppTheme.purple,
        AppTheme.chartOrange,
        AppTheme.successColor,
        AppTheme.errorColor
      ][index % 5];

      return {
        'name': e.key,
        'value': e.value,
        'color': color,
      };
    }).toList();

    final nonEmptyData = data.where((d) => (d['value'] as double) > 0).toList();

    return ProfessionalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                'Intensité par Équipe',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: 'Moyenne d\'heures par personne sur la période.',
                triggerMode: TooltipTriggerMode.tap,
                child: Icon(Icons.info_outline,
                    size: 16, color: AppTheme.greyLight),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Moyenne d\'heures / membre',
            style: TextStyle(fontSize: 12, color: AppTheme.greyDark),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 300,
            child: nonEmptyData.isEmpty
                ? const Center(child: Text("Aucune donnée d'équipe"))
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // --- PARTIE GRAPHIQUE (DONUT) ---
                      Expanded(
                        flex: 5,
                        child: PieChart(
                          PieChartData(
                            sectionsSpace: 2,
                            centerSpaceRadius: 40,
                            pieTouchData: PieTouchData(enabled: true),
                            sections: nonEmptyData.map((d) {
                              return PieChartSectionData(
                                color: d['color'] as Color,
                                value: d['value'] as double,
                                radius: 50,
                                title: formatDuration(d['value'] as double),
                                titleStyle: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 10,
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),

                      const SizedBox(width: 40),

                      // --- PARTIE LÉGENDE ---
                      Expanded(
                        flex: 4,
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: nonEmptyData.map((d) {
                              final formattedValue =
                                  formatDuration(d['value'] as double);
                              final displayLabel = '$formattedValue / pers.';

                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 6.0),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 12,
                                      height: 12,
                                      decoration: BoxDecoration(
                                        color: d['color'] as Color,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            d['name'] as String,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                              height: 1.2,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            displayLabel,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: AppTheme.greyDark,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),

                      const SizedBox(width: 16),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeStats(GlobalStatsLoaded state) {
    return ProfessionalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Horaires Moyens',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
          ),
          const SizedBox(height: 16),
          _buildGlobalTimeRow(
            'Global',
            state.avgArrivalGlobal,
            state.avgDepartureGlobal,
            isHeader: true,
          ),
          const Divider(height: 32),
          ...state.teamArrivals.keys.map((teamName) {
            return _buildGlobalTimeRow(
              teamName,
              state.teamArrivals[teamName] ?? '-',
              state.teamDepartures[teamName] ?? '-',
            );
          }),
        ],
      ),
    );
  }

  Widget _buildGlobalTimeRow(String label, String arrival, String departure,
      {bool isHeader = false}) {
    final style = TextStyle(
      fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
      color: isHeader ? AppTheme.textPrimary : AppTheme.textSecondary,
      fontSize: isHeader ? 16 : 14,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
              child:
                  Text(label, style: style, overflow: TextOverflow.ellipsis)),
          if (isHeader) ...[
            SizedBox(
              width: 80,
              child: const Text(
                "Arrivée",
                style: TextStyle(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(width: 16),
            SizedBox(
              width: 80,
              child: const Text(
                "Départ",
                style: TextStyle(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ),
          ] else ...[
            _buildTimeBadge(arrival, AppTheme.successColor),
            const SizedBox(width: 16),
            _buildTimeBadge(departure, AppTheme.chartOrange),
          ],
        ],
      ),
    );
  }

  Widget _buildTimeBadge(String time, Color color) {
    return Container(
      width: 80,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        time,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
