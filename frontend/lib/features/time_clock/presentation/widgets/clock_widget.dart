import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'dart:ui';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/professional_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/clock_history_list.dart';
import '../../../../core/widgets/app_pagination.dart';
import '../../../../core/utils/api_result.dart';
import '../../../../core/models/models.dart';
import '../../domain/entities/clock_entry.dart';
import '../../domain/repositories/i_clock_repository.dart';

import '../../../authentication/bloc/auth_bloc.dart';
import '../../../authentication/bloc/auth_state.dart';

import '../bloc/clock_action/clock_action_bloc.dart';
import '../bloc/clock_action/clock_action_event.dart';
import '../bloc/clock_action/clock_action_state.dart';
import '../bloc/clock_history/clock_history_bloc.dart';
import '../bloc/clock_history/clock_history_state.dart';
import '../bloc/clock_history/clock_history_event.dart';
import 'dialogs/edit_entry_dialog.dart';

class ClockWidget extends StatefulWidget {
  const ClockWidget({super.key});

  @override
  State<ClockWidget> createState() => _ClockWidgetState();
}

class _ClockWidgetState extends State<ClockWidget> {
  late String _currentTime;
  late String _currentDate;
  late Timer _timer;
  
  int _currentPage = 0;
  int _pageSize = 10;

  final double dailyGoalHours = 7.0;

  @override
  void initState() {
    super.initState();
    _updateTime();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _updateTime());
    
    _loadHistoryAndStatus();
  }
  
  void _loadHistoryAndStatus() {
    final authState = context.read<AuthBloc>().state;
    if (authState.user != null) {
      final now = DateTime.now();
      context.read<ClockHistoryBloc>().add(LoadHistory(
        userId: authState.user!.id,
        start: DateTime(now.year, now.month, now.day),
        end: DateTime(now.year, now.month, now.day, 23, 59, 59),
      ));
      
      context.read<ClockActionBloc>().add(
        LoadCurrentStatus(authState.user!.id),
      );
    }
  }

  void _updateTime() {
    if (!mounted) return;
    final now = DateTime.now();
    setState(() {
      _currentTime = DateFormat('HH:mm:ss').format(now);
      _currentDate = DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(now);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  double _calculateTodayHours(List<ClockEntry> todayEntries, bool isClockedIn, DateTime? lastClockInTime) {
    double totalHours = 0.0;
    final sortedEntries = List<ClockEntry>.from(todayEntries)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    DateTime? lastIn;

    for (var entry in sortedEntries) {
      if (entry.type == ClockType.clockIn) {
        lastIn = entry.timestamp;
      } else if (entry.type == ClockType.clockOut && lastIn != null) {
        totalHours += entry.timestamp.difference(lastIn).inMinutes / 60.0;
        lastIn = null; 
      }
    }

    if (isClockedIn && lastClockInTime != null) {
      final currentSessionDuration = DateTime.now().difference(lastClockInTime).inMinutes / 60.0;
      totalHours += currentSessionDuration;
    }

    return totalHours;
  }

  void _handleClockAction(bool isClockingIn) {
    if (isClockingIn) {
      context.read<ClockActionBloc>().add(const ClockInRequested());
    } else {
      context.read<ClockActionBloc>().add(const ClockOutRequested());
    }
  }

  Future<void> _showEditDialog(ClockEntry entry) async {
    final authState = context.read<AuthBloc>().state;
    final currentUser = authState.user;
    
    final canEditTime = currentUser?.isSuperuser == true || 
                        currentUser?.role == UserRole.manager;
    
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => EditEntryDialog(
        entry: entry,
        canEditTime: canEditTime,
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
      await Future.delayed(const Duration(milliseconds: 100));

      final now = DateTime.now();
      final authState = context.read<AuthBloc>().state;
      
      if (authState.user != null && mounted) {
        context.read<ClockHistoryBloc>().add(LoadHistory(
          userId: authState.user!.id,
          start: DateTime(now.year, now.month, now.day),
          end: DateTime(now.year, now.month, now.day, 23, 59, 59),
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMobile = MediaQuery.of(context).size.width < 600;

    return BlocConsumer<ClockActionBloc, ClockActionState>(
      listener: (context, state) {
        if (state is ClockActionSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✓ ${state.message}'),
              backgroundColor: AppTheme.successColor,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          );
          final now = DateTime.now();
          final authState = context.read<AuthBloc>().state;
          if (authState.user != null) {
            context.read<ClockHistoryBloc>().add(LoadHistory(
              userId: authState.user!.id,
              start: DateTime(now.year, now.month, now.day),
              end: DateTime(now.year, now.month, now.day, 23, 59, 59),
            ));
          }
        } else if (state is ClockActionError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('❌ ${state.message}'),
              backgroundColor: AppTheme.errorColor,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          );
        }
      },
      builder: (context, actionState) {
        final bool isLoading = actionState is ClockActionLoading;
        bool isClockedIn = false;
        DateTime? lastClockInTime;
        if (actionState is ClockActionLoaded) {
          isClockedIn = actionState.isClockedIn;
          if (isClockedIn && actionState.lastEntry != null) {
            lastClockInTime = actionState.lastEntry!.timestamp;
          }
        }

        return BlocBuilder<ClockHistoryBloc, ClockHistoryState>(
          builder: (context, historyState) {
            List<ClockEntry> todayEntries = [];
            if (historyState is HistoryLoaded) {
              todayEntries = historyState.entries;
            }

            final currentHours = _calculateTodayHours(todayEntries, isClockedIn, lastClockInTime);
            final progressPercent = (currentHours / dailyGoalHours).clamp(0.0, 1.0);

            return SingleChildScrollView(
              padding: EdgeInsets.all(isMobile ? 16.0 : 24.0),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Pointage',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: isMobile ? 24 : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Flexible(
                            child: StatusBadge(
                              isActive: isClockedIn,
                              compact: isMobile,
                            ),
                          ),
                          if (isLoading) ...[
                            const SizedBox(width: 12),
                            const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ],
                        ],
                      ),

                      SizedBox(height: isMobile ? 16 : 24),

                      ProfessionalCard(
                        padding: EdgeInsets.all(isMobile ? 20 : 32),
                        elevated: true,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            if (constraints.maxWidth > 700) {
                              return Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: _buildTimerSection(
                                      theme, 
                                      false,
                                      currentHours,
                                      progressPercent,
                                    ),
                                  ),
                                  const SizedBox(width: 32),
                                  Container(
                                    width: 1,
                                    height: 200,
                                    color: AppTheme.dividerColor,
                                  ),
                                  const SizedBox(width: 32),
                                  Expanded(
                                    flex: 2,
                                    child: _buildButtonsSection(theme, false, isClockedIn, isLoading),
                                  ),
                                ],
                              );
                            } else {
                              return Column(
                                children: [
                                  _buildTimerSection(
                                    theme, 
                                    true,
                                    currentHours,
                                    progressPercent,
                                  ),
                                  const SizedBox(height: 24),
                                  Divider(color: AppTheme.dividerColor),
                                  const SizedBox(height: 20),
                                  _buildButtonsSection(theme, true, isClockedIn, isLoading),
                                ],
                              );
                            }
                          },
                        ),
                      ),

                      SizedBox(height: isMobile ? 16 : 24),

                      _buildHistorySection(isMobile, theme, historyState),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildHistorySection(bool isMobile, ThemeData theme, ClockHistoryState historyState) {
    if (historyState is HistoryLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (historyState is HistoryError) {
      return ProfessionalCard(
        padding: EdgeInsets.all(isMobile ? 16 : 20),
        child: Center(
          child: Text(
            'Erreur : ${historyState.message}',
            style: TextStyle(color: AppTheme.errorColor),
          ),
        ),
      );
    }

    final entries = (historyState is HistoryLoaded) ? historyState.entries : <ClockEntry>[];

    if (entries.isEmpty && historyState is HistoryLoaded) {
      return ProfessionalCard(
        padding: EdgeInsets.all(isMobile ? 16 : 20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.infoColor.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.info_outline, color: AppTheme.infoColor, size: isMobile ? 18 : 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'N\'oubliez pas de pointer votre entrée et sortie chaque jour',
                style: theme.textTheme.bodyMedium?.copyWith(color: AppTheme.textSecondary),
              ),
            ),
          ],
        ),
      );
    }

    final totalItems = entries.length;
    final totalPages = (totalItems / _pageSize).ceil();
    if (_currentPage >= totalPages && totalPages > 0) {
      _currentPage = totalPages - 1;
    }
    final start = _currentPage * _pageSize;
    final end = (start + _pageSize) > totalItems ? totalItems : (start + _pageSize);
    final List<ClockEntry> pagedEntries = totalItems == 0 ? <ClockEntry>[] : entries.sublist(start, end);

    return ProfessionalCard(
      padding: EdgeInsets.all(isMobile ? 12 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Derniers pointages',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: pagedEntries.length,
            separatorBuilder: (c, i) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final entry = pagedEntries[index];
              return InkWell(
                onTap: () => _showEditDialog(entry),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: entry.type == ClockType.clockIn
                              ? AppTheme.successColor.withOpacity(0.1)
                              : AppTheme.errorColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          entry.type == ClockType.clockIn
                              ? Icons.login
                              : Icons.logout,
                          color: entry.type == ClockType.clockIn
                              ? AppTheme.successColor
                              : AppTheme.errorColor,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              DateFormat('HH:mm').format(entry.timestamp.toLocal()),
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            if (entry.note != null && entry.note!.isNotEmpty)
                              Text(
                                entry.note!,
                                style: theme.textTheme.bodySmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                      const Icon(Icons.edit, size: 16, color: Colors.grey),
                    ],
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 12),
          AppPagination(
            currentPage: _currentPage,
            totalItems: totalItems,
            pageSize: _pageSize,
            onPageChanged: (page) => setState(() => _currentPage = page),
            onPageSizeChanged: (size) => setState(() {
              _pageSize = size;
              _currentPage = 0;
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildTimerSection(
    ThemeData theme, 
    bool isMobile, 
    double currentHours, 
    double progressPercent
  ) {
    int totalMinutes = (currentHours * 60).round();
    int hours = totalMinutes ~/ 60;
    int minutes = totalMinutes % 60;
    String formattedTime = '${hours}h ${minutes.toString().padLeft(2, '0')}';

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: EdgeInsets.all(isMobile ? 16 : 20),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withOpacity(0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.access_time_rounded,
            size: isMobile ? 36 : 48,
            color: AppTheme.primaryColor,
          ),
        ),
        SizedBox(height: isMobile ? 16 : 24),
        Text(
          _currentTime,
          style: theme.textTheme.displayLarge?.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: isMobile ? 42 : 56,
            color: AppTheme.textPrimary,
            letterSpacing: -2,
            fontFeatures: [const FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _currentDate,
          style: theme.textTheme.titleLarge?.copyWith(
            fontSize: isMobile ? 14 : null,
            color: AppTheme.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
        
        SizedBox(height: isMobile ? 16 : 24),
        
        SizedBox(
          width: 240, 
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Réalisé",
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: formattedTime,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        TextSpan(
                          text: " / ${dailyGoalHours.toInt()}h",
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progressPercent,
                  minHeight: 6,
                  backgroundColor: AppTheme.primaryColor.withOpacity(0.08),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    progressPercent >= 1.0
                        ? AppTheme.successColor
                        : AppTheme.primaryColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildButtonsSection(ThemeData theme, bool isMobile, bool isClockedIn, bool isLoading) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildCompactClockButton(
          icon: Icons.login_rounded,
          label: 'En Service',
          subtitle: 'Pointer l\'arrivée',
          color: AppTheme.successColor,
          isEnabled: !isClockedIn && !isLoading, 
          onPressed: () => _handleClockAction(true),
          isMobile: isMobile,
          context: context,
        ),
        SizedBox(height: isMobile ? 12 : 16),
        _buildCompactClockButton(
          icon: Icons.logout_rounded,
          label: 'Hors Service',
          subtitle: 'Pointer le départ',
          color: AppTheme.errorColor,
          isEnabled: isClockedIn && !isLoading,
          onPressed: () => _handleClockAction(false),
          isMobile: isMobile,
          context: context,
        ),
      ],
    );
  }

  Widget _buildCompactClockButton({
    required IconData icon,
    required String label,
    required String subtitle,
    required Color color,
    required bool isEnabled,
    required VoidCallback onPressed,
    required bool isMobile,
    required BuildContext context,
  }) {
    final theme = Theme.of(context);

    return ProfessionalCard(
      padding: EdgeInsets.zero,
      onTap: isEnabled ? onPressed : null,
      child: Opacity(
        opacity: isEnabled ? 1.0 : 0.5,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 16 : 20,
            vertical: isMobile ? 12 : 16,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: color.withOpacity(0.3),
              width: 2,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(isMobile ? 10 : 12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: isMobile ? 24 : 28,
                ),
              ),
              SizedBox(width: isMobile ? 12 : 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: isMobile ? 15 : null,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: isMobile ? 12 : null,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_rounded,
                color: color,
                size: isMobile ? 18 : 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}