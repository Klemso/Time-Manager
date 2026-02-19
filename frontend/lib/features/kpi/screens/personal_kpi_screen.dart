import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../core/widgets/common_line_chart.dart';
import '../../../core/widgets/professional_card.dart' hide SectionHeader;
import '../../../core/widgets/app_pagination.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/models/models.dart';
import '../../../core/widgets/standard_clock_card.dart';
import '../../../core/widgets/percentage_gauge.dart';
import '../../../core/utils/hour_calculator.dart';
import '../bloc/bloc.dart';
import '../models/personal_kpi.dart';
import '../widgets/kpi_period_header.dart';
import '../widgets/section_header.dart';
import '../utils/kpi_utils.dart';

import '../../time_clock/domain/entities/clock_entry.dart';
import '../../time_clock/domain/repositories/i_clock_repository.dart';
import '../../time_clock/presentation/widgets/dialogs/edit_entry_dialog.dart';
import '../../time_clock/presentation/widgets/dialogs/create_entry_dialog.dart';

class PersonalKpiScreen extends StatefulWidget {
  const PersonalKpiScreen({super.key});

  @override
  State<PersonalKpiScreen> createState() => _PersonalKpiScreenState();
}

class _PersonalKpiScreenState extends State<PersonalKpiScreen> {
  final String _initialPeriod = 'week';

  @override
  void initState() {
    super.initState();
    context
        .read<PersonalKpiBloc>()
        .add(LoadPersonalKpi(period: _initialPeriod));
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PersonalKpiBloc, PersonalKpiState>(
      builder: (context, state) {
        PersonalKpi? dataToShow;
        bool isLoading = false;

        if (state is PersonalKpiLoaded) {
          dataToShow = state.kpi;
        } else if (state is PersonalKpiUpdateSuccess) {
          dataToShow = state.updatedKpi;
        } else if (state is PersonalKpiUpdating) {
          dataToShow = state.kpi;
        } else if (state is PersonalKpiLoading) {
          dataToShow = state.oldKpi;
          isLoading = true;
        } else if (state is PersonalKpiError) {
          dataToShow = state.oldKpi;
        }

        if (dataToShow != null) {
          return Stack(
            children: [
              PersonalKpiScreenContent(
                kpi: dataToShow,
                selectedPeriod: null,
              ),
              if (isLoading)
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(
                    color: AppTheme.primaryColor,
                    backgroundColor: Colors.transparent,
                    minHeight: 3,
                  ),
                ),
            ],
          );
        }

        if (state is PersonalKpiError && dataToShow == null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 48, color: AppTheme.errorColor),
                const SizedBox(height: 24),
                Text('Erreur',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32.0),
                  child: Text(
                    state.message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: AppTheme.textSecondary),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () => context
                      .read<PersonalKpiBloc>()
                      .add(LoadPersonalKpi(period: _initialPeriod)),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Réessayer'),
                ),
              ],
            ),
          );
        }

        return const Center(
            child: CircularProgressIndicator(color: AppTheme.primaryColor));
      },
    );
  }
}

class PersonalKpiScreenContent extends StatefulWidget {
  final PersonalKpi kpi;
  final String? selectedPeriod;

  const PersonalKpiScreenContent({
    super.key,
    required this.kpi,
    this.selectedPeriod,
  });

  @override
  State<PersonalKpiScreenContent> createState() =>
      _PersonalKpiScreenContentState();
}

class _PersonalKpiScreenContentState extends State<PersonalKpiScreenContent> {
  User? _currentUser;

  int _currentPage = 0;
  int _pageSize = 10;
  final List<int> _pageSizeOptions = [5, 10, 25, 50];

  late DateTime _currentDate;
  late String _currentPeriod;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
    _currentDate = DateTime.now();
    _currentPeriod = widget.selectedPeriod ?? 'week';
  }

  Future<void> _loadCurrentUser() async {
    final user = await StorageService.instance.getUser();
    if (mounted) {
      setState(() {
        _currentUser = user;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final kpi = widget.kpi;
    final theme = Theme.of(context);

    final productivityRate = HourCalculator.calculateProductivityPercentage(
        kpi.totalHours, kpi.period);

    return RefreshIndicator(
      onRefresh: () async {
        context.read<PersonalKpiBloc>().add(
              RefreshPersonalKpi(period: _currentPeriod, date: _currentDate),
            );
        await Future.delayed(const Duration(milliseconds: 500));
      },
      color: AppTheme.primaryColor,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            KpiPeriodHeader(
              initialPeriod: _currentPeriod,
              onPeriodChanged: (period, date) {
                setState(() {
                  _currentPeriod = period;
                  _currentDate = date;
                });
                context
                    .read<PersonalKpiBloc>()
                    .add(LoadPersonalKpi(period: period, date: date));
              },
              onRefresh: () {
                context.read<PersonalKpiBloc>().add(
                      RefreshPersonalKpi(
                          period: _currentPeriod, date: _currentDate),
                    );
              },
              canGoNext: false,
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          icon: Icons.calendar_today_rounded,
                          value: '${kpi.daysWorked}',
                          label: 'Jours travaillés',
                          iconColor: AppTheme.primaryColor,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: StatCard(
                          icon: Icons.access_time_rounded,
                          value: formatDuration(kpi.totalHours),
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
                          value: formatDuration(kpi.averageHoursPerDay),
                          label: 'Moyenne / jour',
                          iconColor: AppTheme.accentColor,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: StatCard(
                          icon: Icons.flag_rounded,
                          value: '${kpi.entriesCount}',
                          label: 'Pointages',
                          iconColor: AppTheme.infoColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: PercentageGauge(
                            rate: productivityRate,
                            title: 'Taux de présence',
                            icon: Icons.speed_rounded,
                            isHighGood: true,
                            threshold: 95.0,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: PercentageGauge(
                            rate: kpi.latenessRate,
                            title: 'Taux de retard',
                            icon: Icons.schedule_rounded,
                            isHighGood: false,
                            threshold: 5.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  SectionHeader(
                    title: _currentPeriod == 'month'
                        ? 'Heures ce mois'
                        : 'Heures cette semaine',
                    subtitle: 'Évolution quotidienne',
                  ),
                  _buildChart(kpi.entries, _currentPeriod),
                  const SizedBox(height: 28),
                  SectionHeader(
                    title: 'Détail des pointages',
                    subtitle: '${kpi.entries.length} entrées',
                    trailing: (_currentUser != null && 
                               (_currentUser!.isSuperuser || _currentUser!.role == UserRole.manager))
                        ? ElevatedButton.icon(
                            onPressed: _showAddEntryDialog,
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Ajouter'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryColor,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          )
                        : Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                  ),
                  if (kpi.entries.isEmpty)
                    ProfessionalCard(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(48.0),
                          child: Column(
                            children: [
                              Icon(Icons.event_busy,
                                  size: 48, color: AppTheme.textDisabled),
                              const SizedBox(height: 16),
                              Text(
                                'Aucune entrée',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    ..._buildPagedEntries(kpi.entries),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChart(List<ClockEntryDetail> entries, String period) {
    final dailyHours = _calculateDailyHours(entries);
    final isMonth = period == 'month';

    DateTime startDate;
    DateTime endDate;
    final now = _currentDate;

    if (isMonth) {
      startDate = DateTime(now.year, now.month, 1);
      endDate = DateTime(now.year, now.month + 1, 0);
    } else {
      startDate = now.subtract(Duration(days: now.weekday - 1));
      endDate = startDate.add(const Duration(days: 6));
    }

    final spots = <FlSpot>[];
    final bottomTitles = <String>[];

    final int daysCount = endDate.difference(startDate).inDays + 1;

    for (int i = 0; i < daysCount; i++) {
      final date = startDate.add(Duration(days: i));

      final dateKey = DateTime(date.year, date.month, date.day);

      final hours = dailyHours[dateKey] ?? 0.0;

      spots.add(FlSpot(i.toDouble(), hours));

      if (isMonth) {
        bottomTitles.add(DateFormat('dd/MM').format(date));
      } else {
        bottomTitles.add(DateFormat('dd/MM').format(date));
      }
    }

    return CommonLineChart(
      title: isMonth ? 'Heures du mois' : 'Heures de la semaine',
      spots: spots,
      bottomTitles: bottomTitles,
    );
  }

  Map<DateTime, double> _calculateDailyHours(List<ClockEntryDetail> entries) {
    final dailyHours = <DateTime, double>{};

    final sortedEntries = List<ClockEntryDetail>.from(entries)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    ClockEntryDetail? lastIn;

    for (final entry in sortedEntries) {
      final localTime = entry.timestamp.toLocal();
      final dateKey = DateTime(localTime.year, localTime.month, localTime.day);

      if (entry.type == 'IN') {
        lastIn = entry;
      } else if (entry.type == 'OUT' && lastIn != null) {
        final duration = entry.timestamp.difference(lastIn.timestamp);
        final hours = duration.inMinutes / 60.0;

        dailyHours[dateKey] = (dailyHours[dateKey] ?? 0.0) + hours;
        lastIn = null;
      }
    }
    return dailyHours;
  }

  Widget _buildEntryTile(ClockEntryDetail entry) {
    final isPending = entry.id.startsWith('tmp-');
    final canDelete = _currentUser != null && 
                     (_currentUser!.isSuperuser || _currentUser!.role == UserRole.manager);

    final clockEntry = ClockEntry(
      id: entry.id,
      userId: _currentUser?.id ?? '',
      type: entry.type == 'IN' ? ClockType.clockIn : ClockType.clockOut,
      timestamp: entry.timestamp,
      note: entry.note.isNotEmpty ? entry.note : null,
    );

    return Stack(
      children: [
        StandardClockCard(
          entry: clockEntry,
          onEdit: () => _showEditEntryDialog(entry),
          onDelete: canDelete ? () => _showDeleteEntryDialog(entry) : null,
        ),
        if (isPending)
          Positioned(
            right: 24,
            top: 12,
            child: Row(
              children: [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'En attente',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
      ],
    );
  }

  List<Widget> _buildPagedEntries(List<ClockEntryDetail> allEntries) {
    final sortedEntries = List<ClockEntryDetail>.from(allEntries)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    final total = sortedEntries.length;
    final totalPages = (total / _pageSize).ceil();

    if (_currentPage >= totalPages && totalPages > 0) {
      _currentPage = totalPages - 1;
    }
    if (_currentPage < 0) _currentPage = 0;

    final start = _currentPage * _pageSize;
    final end = (start + _pageSize) > total ? total : (start + _pageSize);
    final pageEntries = sortedEntries.sublist(start, end);

    final widgets = <Widget>[];
    widgets.addAll(pageEntries.map((entry) => _buildEntryTile(entry)).toList());

    widgets.add(const SizedBox(height: 12));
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
        pageSizeOptions: _pageSizeOptions,
      ),
    );

    return widgets;
  }

  void _showEditEntryDialog(ClockEntryDetail entryDetail) async {
    if (_currentUser == null) return;

    final entry = ClockEntry(
      id: entryDetail.id,
      userId: _currentUser?.id ?? '',
      type: entryDetail.type == 'IN' ? ClockType.clockIn : ClockType.clockOut,
      timestamp: entryDetail.timestamp,
      note: entryDetail.note,
    );

    final canEditTime =
        _currentUser!.isSuperuser || _currentUser!.role == UserRole.manager;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => EditEntryDialog(
        entry: entry,
        canEditTime: canEditTime,
        onSave: (newTime, newNote) async {
          final updates = <String, dynamic>{
            'note': newNote,
          };

          if (newTime != null) {
            updates['timestamp'] = newTime.toUtc().toIso8601String();
          }

          context.read<PersonalKpiBloc>().add(
                UpdateClockEntry(
                  clockId: entry.id,
                  updates: updates,
                  currentPeriod: _currentPeriod,
                ),
              );
          await Future.delayed(const Duration(milliseconds: 300));
          if (mounted) {
            context.read<PersonalKpiBloc>().add(
                RefreshPersonalKpi(period: _currentPeriod, date: _currentDate));
          }
        },
      ),
    );
  }

  Future<void> _showDeleteEntryDialog(ClockEntryDetail entryDetail) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer le pointage'),
        content: const Text('Êtes-vous sûr de vouloir supprimer ce pointage ?'),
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
      context.read<PersonalKpiBloc>().add(
            DeleteClockEntry(
              clockId: entryDetail.id,
              currentPeriod: _currentPeriod,
            ),
          );
      await Future.delayed(const Duration(milliseconds: 300));
      if (mounted) {
        context.read<PersonalKpiBloc>().add(
              RefreshPersonalKpi(period: _currentPeriod, date: _currentDate),
            );
      }
    }
  }

  Future<void> _showAddEntryDialog() async {
    if (_currentUser == null) return;

    await showDialog(
      context: context,
      builder: (context) => CreateEntryDialog(
        onSave: (type, timestamp, note) async {
          final result = await context.read<IClockRepository>().createEntry(
                userId: _currentUser!.id,
                type: type,
                timestamp: timestamp,
                note: note,
              );

          if (mounted) {
            if (result is ApiSuccess<ClockEntry>) {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Pointage ajouté avec succès'),
                  backgroundColor: AppTheme.successColor,
                ),
              );
              context.read<PersonalKpiBloc>().add(
                    RefreshPersonalKpi(
                        period: _currentPeriod, date: _currentDate),
                  );
            } else if (result is ApiFailure<ClockEntry>) {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Erreur: ${result.message}'),
                  backgroundColor: AppTheme.errorColor,
                ),
              );
            }
          }
        },
      ),
    );
  }
}
