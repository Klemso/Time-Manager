import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/models/user.dart';
import '../../../../core/models/team.dart';
import '../../../../core/widgets/user_performance_dashboard.dart';
import '../../../../core/widgets/period_filter_bar.dart';
import '../../kpi/widgets/kpi_period_header.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/api_result.dart';
import '../../../../core/api/api_service.dart';
import '../../../../core/services/storage_service.dart';
import '../../time_clock/domain/repositories/i_clock_repository.dart';
import '../../time_clock/domain/entities/clock_entry.dart';
import '../../time_clock/presentation/widgets/dialogs/edit_entry_dialog.dart';
import '../../time_clock/presentation/widgets/dialogs/create_entry_dialog.dart';
import '../bloc/employee_detail_bloc.dart';
import '../bloc/employee_detail_event.dart';
import '../bloc/employee_detail_state.dart';
import '../repositories/team_repository.dart';
import '../../admin_dashboard/repositories/admin_dashboard_repository.dart';
import '../../time_clock/domain/entities/clock_entry.dart';

class EmployeeDetailScreen extends StatelessWidget {
  final User user;
  final String? teamId;
  final String? teamName;

  const EmployeeDetailScreen({
    Key? key,
    required this.user,
    this.teamId,
    this.teamName,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Récupérer les services de base pour créer le repo et charger l'utilisateur complet
    final apiService = context.read<ApiService>();
    final storageService = context.read<StorageService>();

    // Créer le repository pour charger l'utilisateur complet (notamment le téléphone)
    final adminRepository = AdminDashboardRepository(
      apiService: apiService,
      storageService: storageService,
    );

    return BlocProvider(
      create: (context) => EmployeeDetailBloc(
        clockRepository: context.read<IClockRepository>(),
        adminRepository: adminRepository,
      )..add(LoadEmployeeDetails(user: user)),
      child: _EmployeeDetailView(user: user, teamId: teamId, teamName: teamName),
    );
  }
}

class _EmployeeDetailView extends StatefulWidget {
  final User user;
  final String? teamId;
  final String? teamName;

  const _EmployeeDetailView({
    Key? key,
    required this.user,
    this.teamId,
    this.teamName,
  }) : super(key: key);

  @override
  State<_EmployeeDetailView> createState() => _EmployeeDetailViewState();
}

class _EmployeeDetailViewState extends State<_EmployeeDetailView> {
  TimeRangeFilter _timeFilter = TimeRangeFilter.week;
  String _selectedPeriod = 'week';
  late DateTime _startDate;
  late DateTime _endDate;
  DateTime _currentNavigationDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _initializeDateRange();
  }

  void _initializeDateRange() {
    final now = DateTime.now();
    _startDate = now.subtract(Duration(days: now.weekday - 1));
    _endDate = now;
  }

  void _onTimeFilterChanged(TimeRangeFilter filter) {
    setState(() {
      _timeFilter = filter;
      _currentNavigationDate = DateTime.now();
      _updateDateRange();
    });
  }

  void _updateDateRange() {
    final now = _currentNavigationDate;
    switch (_timeFilter) {
      case TimeRangeFilter.day:
        _startDate = DateTime(now.year, now.month, now.day);
        _endDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
        break;
      case TimeRangeFilter.week:
        _startDate = now.subtract(Duration(days: now.weekday - 1));
        _endDate = now.add(Duration(days: 7 - now.weekday));
        break;
      case TimeRangeFilter.month:
        _startDate = DateTime(now.year, now.month, 1);
        _endDate = DateTime(now.year, now.month + 1, 0);
        break;
      case TimeRangeFilter.year:
        _startDate = DateTime(now.year, 1, 1);
        _endDate = DateTime(now.year, 12, 31);
        break;
    }
    _loadData();
  }

  void _previousPeriod() {
    setState(() {
      switch (_timeFilter) {
        case TimeRangeFilter.day:
          _currentNavigationDate =
              _currentNavigationDate.subtract(const Duration(days: 1));
          break;
        case TimeRangeFilter.week:
          _currentNavigationDate =
              _currentNavigationDate.subtract(const Duration(days: 7));
          break;
        case TimeRangeFilter.month:
          _currentNavigationDate = DateTime(
              _currentNavigationDate.year, _currentNavigationDate.month - 1);
          break;
        case TimeRangeFilter.year:
          _currentNavigationDate = DateTime(_currentNavigationDate.year - 1);
          break;
      }
      _updateDateRange();
    });
  }

  void _nextPeriod() {
    setState(() {
      switch (_timeFilter) {
        case TimeRangeFilter.day:
          _currentNavigationDate =
              _currentNavigationDate.add(const Duration(days: 1));
          break;
        case TimeRangeFilter.week:
          _currentNavigationDate =
              _currentNavigationDate.add(const Duration(days: 7));
          break;
        case TimeRangeFilter.month:
          _currentNavigationDate = DateTime(
              _currentNavigationDate.year, _currentNavigationDate.month + 1);
          break;
        case TimeRangeFilter.year:
          _currentNavigationDate = DateTime(_currentNavigationDate.year + 1);
          break;
      }
      _updateDateRange();
    });
  }

  void _loadData() {
    context.read<EmployeeDetailBloc>().add(
          LoadEmployeeDetails(
            user: widget.user,
            startDate: _startDate,
            endDate: _endDate,
            filter: _timeFilter,
          ),
        );
  }

  Future<void> _showEditClockDialog(ClockEntry entry) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => EditEntryDialog(
        entry: entry,
        canEditTime: true,
        onSave: (newTimestamp, newNote) async {
          final repo = context.read<IClockRepository>();
          final result = await repo.updateEntry(
            entryId: entry.id,
            timestamp: newTimestamp,
            note: newNote,
          );

          if (result is! ApiSuccess) {
            throw Exception((result as ApiFailure).message);
          }
        },
      ),
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pointage mis à jour'),
          backgroundColor: AppTheme.successColor,
        ),
      );
      _loadData();
    }
  }

  String _getPeriodLabel() {
    return '${_startDate.day}/${_startDate.month} - ${_endDate.day}/${_endDate.month}';
  }

  Future<void> _showConfirmRemoveDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Retirer le membre'),
        content: Text(
            'Voulez-vous vraiment retirer ${widget.user.firstName} ${widget.user.lastName} de l\'équipe ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: const Text('Retirer'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await context.read<TeamRepository>().removeTeamMember(
              teamId: widget.teamId!,
              userId: widget.user.id,
            );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Membre retiré avec succès'),
              backgroundColor: Colors.green,
            ),
          );
          // Revenir en passant true pour signifier au parent de recharger
          Navigator.pop(context, true);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erreur: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _showCreateClockDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => CreateEntryDialog(
        onSave: (type, timestamp, note) async {
          final repo = context.read<IClockRepository>();
          final result = await repo.createEntry(
            userId: widget.user.id,
            type: type,
            timestamp: timestamp,
            note: note,
          );
        },
      ),
    );

    if (result == true && mounted) {
      _loadData();
    }
  }

  Future<void> _showDeleteClockDialog(ClockEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer le pointage'),
        content: Text(
            'Êtes-vous sûr de vouloir supprimer ce pointage ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        final result = await context.read<IClockRepository>().deleteEntry(entry.id);
        if (result is ApiSuccess && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pointage supprimé'),
              backgroundColor: AppTheme.successColor,
            ),
          );
          _loadData();
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erreur: ${(result as ApiFailure).message}'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erreur: $e'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              ),
              const SizedBox(width: 8),
              Text(
                '${widget.user.firstName} ${widget.user.lastName}',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
        ),
        Expanded(
          child: BlocBuilder<EmployeeDetailBloc, EmployeeDetailState>(
            builder: (context, state) {
              if (state is EmployeeDetailLoading) {
                return const Center(child: CircularProgressIndicator());
              } else if (state is EmployeeDetailError) {
                return Center(child: Text('Erreur: ${state.message}'));
              } else if (state is EmployeeDetailLoaded) {
                return UserPerformanceDashboard(
                  user: state.user,
                  team: widget.teamId != null
                      ? Team(
                          id: widget.teamId!,
                          name: widget.teamName ?? '',
                          description: '',
                        )
                      : null,
                  stats: state.stats,
                  latenessRate: state.latenessRate,
                  chartData: state.chartData,
                  clockEntries: state.entries,
                  readOnly: false,
                  onEditClock: _showEditClockDialog,
                  onAddClock: _showCreateClockDialog,
                  onDeleteClock: _showDeleteClockDialog,
                  onRemoveFromTeam:
                      widget.teamId != null && widget.teamId!.isNotEmpty
                          ? _showConfirmRemoveDialog
                          : null,
                  headerWidget: KpiPeriodHeader(
                    initialPeriod: _selectedPeriod,
                    onPeriodChanged: (period, date) {
                      setState(() {
                        _selectedPeriod = period;
                        _currentNavigationDate = date;
                        _timeFilter = period == 'month' ? TimeRangeFilter.month : TimeRangeFilter.week;
                      });
                      _updateDateRange();
                    },
                    onRefresh: _loadData,
                    canGoNext: _currentNavigationDate.isBefore(DateTime.now()),
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ),
      ],
    );
  }
}
