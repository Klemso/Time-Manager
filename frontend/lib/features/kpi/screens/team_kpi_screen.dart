import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_bar_actions.dart';
import '../../../core/models/user.dart';
import '../../../core/widgets/common_bar_chart.dart';
import '../../../core/utils/hour_calculator.dart';
import '../../../core/widgets/percentage_gauge.dart';
import '../../admin_dashboard/widgets/shared/admin_stats_card.dart';
import '../../admin_dashboard/widgets/shared/admin_info_card.dart';
import '../../team_management/screens/employee_detail_screen.dart';
import '../../dashboard/dashboard_layout.dart';
import '../../dashboard/mobile_layout.dart';
import '../../../core/routes/app_routes.dart';
import '../../authentication/bloc/auth_bloc.dart';
import '../../admin_dashboard/bloc/admin_dashboard_bloc.dart';
import '../../admin_dashboard/bloc/admin_dashboard_state.dart' as admin_state;
import '../bloc/bloc.dart';
import '../models/team_kpi.dart';
import '../widgets/widgets.dart';
import '../widgets/kpi_period_header.dart';
import '../utils/kpi_utils.dart';
import '../../admin_dashboard/widgets/dialogs/team_dialogs.dart';
import '../../user_management/repositories/user_management_repository.dart';
import '../../team_management/repositories/team_repository.dart';
import '../../../core/models/team.dart';
import '../../../core/api/api_service.dart';
import '../../../core/services/storage_service.dart';

class TeamKpiScreen extends StatefulWidget {
  const TeamKpiScreen({super.key});

  @override
  State<TeamKpiScreen> createState() => _TeamKpiScreenState();
}

class _TeamKpiScreenState extends State<TeamKpiScreen> {
  final String _initialPeriod = 'week';

  @override
  void initState() {
    super.initState();
    context.read<TeamKpiBloc>().add(LoadTeamKpi(period: _initialPeriod));
  }

  @override
  Widget build(BuildContext context) {
    return _buildBody();
  }

  Widget _buildBody() {
    return BlocBuilder<TeamKpiBloc, TeamKpiState>(
      builder: (context, state) {
        TeamKpi? dataToShow;
        bool isLoading = false;

        if (state is TeamKpiNoTeam) {
          return _buildNoTeamWidget();
        }

        if (state is TeamKpiLoaded) {
          dataToShow = state.kpi;
        } else if (state is TeamKpiLoading) {
          dataToShow = state.oldKpi;
          isLoading = true;
        } else if (state is TeamKpiError) {
          dataToShow = state.oldKpi;
        }

        if (dataToShow != null) {
          return Stack(
            children: [
              TeamKpiScreenContent(
                teamKpi: dataToShow,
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

        if (state is TeamKpiError && dataToShow == null) {
          return _buildErrorWidget(state.message);
        }

        return const Center(
          child: CircularProgressIndicator(color: AppTheme.primaryColor),
        );
      },
    );
  }

  Widget _buildNoTeamWidget() {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.groups_outlined,
                size: 64, color: AppTheme.primaryColor),
          ),
          const SizedBox(height: 24),
          Text(
            'Aucune équipe assignée',
            style: theme.textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Text(
              'Vous n\'avez pas encore d\'équipe à gérer.\nContactez votre administrateur.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: AppTheme.textSecondary),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => context
                .read<TeamKpiBloc>()
                .add(LoadTeamKpi(period: _initialPeriod)),
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorWidget(String message) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.errorColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child:
                Icon(Icons.error_outline, size: 48, color: AppTheme.errorColor),
          ),
          const SizedBox(height: 24),
          Text('Erreur', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: AppTheme.textSecondary),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => context
                .read<TeamKpiBloc>()
                .add(LoadTeamKpi(period: _initialPeriod)),
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }
}

class TeamKpiScreenContent extends StatefulWidget {
  final String? selectedPeriod;
  final TeamKpi? teamKpi;

  const TeamKpiScreenContent({
    super.key,
    this.selectedPeriod,
    this.teamKpi,
  });

  @override
  State<TeamKpiScreenContent> createState() => _TeamKpiScreenContentState();
}

class _TeamKpiScreenContentState extends State<TeamKpiScreenContent> {
  late String _currentPeriod;

  @override
  void initState() {
    super.initState();
    _currentPeriod = widget.selectedPeriod ?? 'week';
  }

  @override
  Widget build(BuildContext context) {
    final kpi = widget.teamKpi;
    if (kpi == null) return const SizedBox.shrink();

    final stats = _calculateTeamStats(kpi);
    final chartData = _prepareChartData(kpi);

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 1200;

    return BlocListener<AdminDashboardBloc, admin_state.AdminDashboardState>(
      listener: (context, state) {
        if (state is admin_state.TeamUpdated) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppTheme.successColor,
            ),
          );
        } else if (state is admin_state.TeamMemberOperationSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppTheme.successColor,
            ),
          );
        } else if (state is admin_state.AdminDashboardError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppTheme.errorColor,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      },
      child: ScaffoldMessenger(
        child: Builder(
          builder: (context) {
            return Scaffold(
              backgroundColor: Colors.transparent,
              body: Column(
                children: [
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async {
                        context.read<TeamKpiBloc>().add(
                              RefreshTeamKpi(
                                  period: 'week', date: DateTime.now()),
                            );
                        await Future.delayed(const Duration(milliseconds: 500));
                      },
                      color: AppTheme.primaryColor,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            KpiPeriodHeader(
                              initialPeriod: _currentPeriod,
                              onPeriodChanged: (period, date) {
                                setState(() {
                                  _currentPeriod = period;
                                });
                                context.read<TeamKpiBloc>().add(
                                    LoadTeamKpi(period: period, date: date));
                              },
                              onRefresh: () {
                                context.read<TeamKpiBloc>().add(
                                      RefreshTeamKpi(
                                          period: 'week', date: DateTime.now()),
                                    );
                              },
                              canGoNext: false,
                            ),
                            const SizedBox(height: 24),
                            if (isMobile) ...[
                              _buildTeamHeader(kpi),
                              const SizedBox(height: 24),
                              AdminStatsCard(
                                title: 'Statistiques',
                                stats: stats,
                              ),
                              const SizedBox(height: 24),
                              PercentageGauge(
                                rate: kpi.latenessRate,
                                title: 'Taux de retard',
                                icon: Icons.schedule_rounded,
                                isHighGood: false,
                                threshold: 5.0,
                              ),
                            ] else
                              IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: _buildTeamHeader(kpi),
                                    ),
                                    const SizedBox(width: 24),
                                    Expanded(
                                      flex: 2,
                                      child: AdminStatsCard(
                                        title: 'Statistiques',
                                        stats: stats,
                                      ),
                                    ),
                                    const SizedBox(width: 24),
                                    Expanded(
                                      flex: 1,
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
                            const SizedBox(height: 24),
                            _buildWorkHoursChart(chartData),
                            const SizedBox(height: 24),
                            TeamMembersList(
                              members: kpi.members,
                              showLateness: !(context
                                      .read<AuthBloc>()
                                      .state
                                      .isEmployee &&
                                  !context.read<AuthBloc>().state.isManager &&
                                  !context.read<AuthBloc>().state.isAdmin &&
                                  !context.read<AuthBloc>().state.isSuperuser),
                              onAddMember: (context
                                          .read<AuthBloc>()
                                          .state
                                          .isEmployee &&
                                      !context
                                          .read<AuthBloc>()
                                          .state
                                          .isManager &&
                                      !context.read<AuthBloc>().state.isAdmin &&
                                      !context
                                          .read<AuthBloc>()
                                          .state
                                          .isSuperuser)
                                  ? null
                                  : () => _showAddMemberDialog(context, kpi),
                              onMemberTap: (context
                                          .read<AuthBloc>()
                                          .state
                                          .isManager &&
                                      !context.read<AuthBloc>().state.isAdmin &&
                                      !context
                                          .read<AuthBloc>()
                                          .state
                                          .isSuperuser)
                                  ? (member) {
                                      final user = User(
                                        id: member.userId,
                                        email: member.email,
                                        firstName: member.firstName,
                                        lastName: member.lastName,
                                        phone: '',
                                        role: UserRole.employee,
                                        isActive: true,
                                      );

                                      final authState =
                                          context.read<AuthBloc>().state;
                                      int navIndex = 2;
                                      if (authState.isSuperuser) {
                                        navIndex = 4;
                                      }

                                      final isMobile =
                                          MediaQuery.of(context).size.width <
                                              1200;

                                      Widget destination = DashboardLayout(
                                        currentSelectedIndex: navIndex,
                                        currentContent: EmployeeDetailScreen(
                                          user: user,
                                          teamId: kpi.teamId,
                                          teamName: kpi.teamName,
                                        ),
                                      );

                                      if (isMobile) {
                                        destination = MobileLayout(
                                          currentContent: EmployeeDetailScreen(
                                            user: user,
                                            teamId: kpi.teamId,
                                            teamName: kpi.teamName,
                                          ),
                                          currentRoute: AppRoutes.teamKpi,
                                        );
                                      }

                                      Navigator.push(
                                        context,
                                        PageRouteBuilder(
                                          pageBuilder: (context, animation,
                                                  secondaryAnimation) =>
                                              destination,
                                          transitionDuration: Duration.zero,
                                          reverseTransitionDuration:
                                              Duration.zero,
                                        ),
                                      ).then((result) {
                                        // Si on revient avec true, cela signifie qu'il faut recharger les données
                                        if (result == true) {
                                          context.read<TeamKpiBloc>().add(
                                                RefreshTeamKpi(
                                                  period: _currentPeriod,
                                                  date: DateTime.now(),
                                                ),
                                              );
                                        }
                                      });
                                    }
                                  : null,
                            ),
                            const SizedBox(height: 40),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Map<String, String> _calculateTeamStats(TeamKpi kpi) {
    final activeMembers =
        kpi.members.where((m) => (m.entriesCount % 2) == 1).length;

    final totalHoursStr = formatDuration(kpi.totalHours);

    final avgStr = formatDuration(kpi.averageHoursPerMember);

    double expectedHoursPerMember = 35.0;

    if (_currentPeriod == 'day') {
      expectedHoursPerMember = 7.0;
    } else if (_currentPeriod == 'month') {
      expectedHoursPerMember = 151.0;
    } else if (_currentPeriod == 'year') {
      expectedHoursPerMember = 1680.0;
    }

    final totalExpectedHours = expectedHoursPerMember * kpi.teamMembersCount;

    final averageHoursReal =
        kpi.teamMembersCount > 0 ? kpi.totalHours / kpi.teamMembersCount : 0.0;

    final productivity = HourCalculator.calculateProductivityRate(
        averageHoursReal, _currentPeriod);

    return {
      'Membres actifs': '$activeMembers / ${kpi.teamMembersCount}',
      'Heures totales': totalHoursStr,
      'Moyenne/membre': avgStr,
      'Taux de présence': productivity,
    };
  }

  List<Map<String, dynamic>> _prepareChartData(TeamKpi kpi) {
    final chartData = <Map<String, dynamic>>[];

    for (var member in kpi.members) {
      String label = member.username;
      if (member.firstName.isNotEmpty || member.lastName.isNotEmpty) {
        label = '${member.firstName} ${member.lastName}'.trim();
      }

      chartData.add({
        'label': label,
        'value': member.totalHours,
      });
    }

    chartData
        .sort((a, b) => (b['value'] as double).compareTo(a['value'] as double));

    if (chartData.length > 10) {
      return chartData.sublist(0, 10);
    }

    return chartData;
  }

  Widget _buildTeamHeader(TeamKpi kpi) {
    String managerName = kpi.managerUsername;
    if (kpi.managerFirstName.isNotEmpty || kpi.managerLastName.isNotEmpty) {
      managerName = '${kpi.managerFirstName} ${kpi.managerLastName}'.trim();
    }

    final managerInitials =
        managerName.isNotEmpty ? managerName[0].toUpperCase() : '?';

    final infoWidgets = <String, Widget>{
      'Manager': Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 10,
            backgroundColor: AppTheme.secondaryColor.withOpacity(0.1),
            child: Text(
              managerInitials,
              style: TextStyle(
                  fontSize: 8,
                  color: AppTheme.secondaryColor,
                  fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            managerName,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ],
      ),
      'Effectif': Text(
        '${kpi.teamMembersCount} membre${kpi.teamMembersCount > 1 ? 's' : ''}',
        style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
      ),
    };

    if (kpi.teamDescription.isNotEmpty) {
      infoWidgets['Description'] = ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Text(
          kpi.teamDescription,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14, height: 1.3),
        ),
      );
    }

    return AdminInfoCard(
      title: kpi.teamName,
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
    );
  }

  Widget _buildWorkHoursChart(List<Map<String, dynamic>> chartData) {
    return SizedBox(
      height: 420,
      child: CommonBarChart(
        title: 'Évolution des heures de l\'équipe',
        data: chartData,
      ),
    );
  }

  Future<void> _showAddMemberDialog(BuildContext context, TeamKpi kpi) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final apiService = context.read<ApiService>();
      final storageService = context.read<StorageService>();

      final teamRepo = context.read<TeamRepository>();
      final userRepo = UserManagementRepository(
          apiService: apiService, storageService: storageService);

      final allUsers = await userRepo.getUsers();
      final allTeams = await teamRepo.getTeams();

      if (!context.mounted) return;
      Navigator.pop(context);

      final team = Team(
        id: kpi.teamId,
        name: kpi.teamName,
        description: kpi.teamDescription,
        managerId: kpi.managerId,
        members: kpi.members
            .map((m) => TeamMember(
                  id: m.userId,
                  user: User(
                    id: m.userId,
                    email: m.email,
                    firstName: m.firstName,
                    lastName: m.lastName,
                    phone: '',
                    role: UserRole.employee,
                    isActive: true,
                  ),
                ))
            .toList(),
      );

      await TeamDialogs.showAddMembersDialog(
        context,
        team,
        allUsers,
        allTeams,
        onAdd: (selectedUsers) async {
          int successCount = 0;
          List<String> errors = [];
          String? firstErrorMessage;

          for (final user in selectedUsers) {
            try {
              await teamRepo.addTeamMember(teamId: team.id, userId: user.id);
              successCount++;
            } catch (e) {
              String errorMessage = e.toString();

              if (e is Exception) {
                final errorString = e.toString();
                if (errorString.contains('error') ||
                    errorString.contains('message')) {
                  errorMessage = errorString;
                }
              }

              if (firstErrorMessage == null) {
                firstErrorMessage = errorMessage;
              }

              errors.add("${user.firstName}: Erreur lors de l'ajout");
              print("Erreur ajout membre: $e");
            }
          }

          if (!context.mounted) return;

          if (errors.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('$successCount membre(s) ajouté(s) avec succès'),
                backgroundColor: AppTheme.successColor,
              ),
            );

            context.read<TeamKpiBloc>().add(
                  RefreshTeamKpi(period: _currentPeriod, date: DateTime.now()),
                );
          } else {
            // Afficher le message d'erreur exact de l'API s'il existe
            final messageToShow = firstErrorMessage ??
                (successCount > 0
                    ? '$successCount ajouté(s), mais certains membres n\'ont pas pu être ajoutés.'
                    : 'Certains membres n\'ont pas pu être ajoutés.');

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(messageToShow),
                backgroundColor: AppTheme.errorColor,
                duration: const Duration(seconds: 4),
              ),
            );

            if (successCount > 0) {
              context.read<TeamKpiBloc>().add(
                    RefreshTeamKpi(
                        period: _currentPeriod, date: DateTime.now()),
                  );
            }
          }
        },
      );
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur d\'initialisation: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
}
