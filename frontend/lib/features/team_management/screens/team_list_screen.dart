import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/team.dart';
import '../../../core/widgets/stat_card.dart';
import '../../authentication/bloc/auth_bloc.dart';
import '../../authentication/bloc/auth_state.dart';
import '../bloc/team_management_bloc.dart';
import '../repositories/team_repository.dart';
import '../../user_management/repositories/user_management_repository.dart';
import '../widgets/team_card.dart';
import '../widgets/team_details_dialog.dart';

class TeamListScreen extends StatefulWidget {
  const TeamListScreen({Key? key}) : super(key: key);

  @override
  State<TeamListScreen> createState() => _TeamListScreenState();
}

class _TeamListScreenState extends State<TeamListScreen> {
  @override
  void initState() {
    super.initState();
    _loadTeams();
  }

  void _loadTeams() {
    context.read<TeamManagementBloc>().add(LoadTeams());
  }

  void _showTeamDetails(Team team) {
    showDialog(
      context: context,
      builder: (dialogContext) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<TeamManagementBloc>()),
        ],
        child: MultiRepositoryProvider(
          providers: [
            RepositoryProvider.value(value: context.read<UserManagementRepository>()),
            RepositoryProvider.value(value: context.read<TeamRepository>()),
          ],
          child: TeamDetailsDialog(
            team: team,
            onTeamUpdated: _loadTeams,
            onTeamDeleted: _loadTeams,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        final user = authState.user;
        if (user == null) {
          return const Center(
            child: Text('Utilisateur non connecté'),
          );
        }

        if (!authState.canAdminister) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.block,
                  size: 80,
                  color: AppTheme.errorColor,
                ),
                const SizedBox(height: 24),
                const Text(
                  'Accès réservé',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Seul un administrateur ou un manager peut accéder à cette page',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }

        return BlocBuilder<TeamManagementBloc, TeamManagementState>(
          builder: (context, state) {
            if (state is TeamManagementLoading) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (state is TeamManagementError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.errorColor.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.error_outline,
                        size: 64,
                        color: AppTheme.errorColor,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Erreur de chargement',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Text(
                        state.message,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: _loadTeams,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Réessayer'),
                    ),
                  ],
                ),
              );
            }

            if (state is TeamsLoaded) {
              if (state.teams.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(32),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.groups_outlined,
                          size: 80,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Aucune équipe',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Les équipes créées apparaîtront ici',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () async => _loadTeams(),
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Container(
                        margin: const EdgeInsets.all(16),
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.borderColor),
                        ),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final isMobile = constraints.maxWidth < 600;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Vue d\'ensemble',
                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                                const SizedBox(height: 20),
                                isMobile
                                    ? Column(
                                        children: [
                                          StatCard(
                                            icon: Icons.groups,
                                            label: 'Équipes',
                                            value: state.teams.length.toString(),
                                            iconColor: AppTheme.primaryColor,
                                          ),
                                          const SizedBox(height: 12),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: StatCard(
                                                  icon: Icons.person,
                                                  label: 'Membres',
                                                  value: state.teams
                                                      .fold<int>(
                                                        0,
                                                        (sum, team) =>
                                                            sum + team.members.length,
                                                      )
                                                      .toString(),
                                                  iconColor: AppTheme.primaryColor,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: StatCard(
                                                  icon: Icons.supervisor_account,
                                                  label: 'Managers',
                                                  value: state.teams.length.toString(),
                                                  iconColor: AppTheme.successColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      )
                                    : Row(
                                        children: [
                                          Expanded(
                                            child: StatCard(
                                              icon: Icons.groups,
                                              label: 'Équipes',
                                              value: state.teams.length.toString(),
                                              iconColor: AppTheme.primaryColor,
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: StatCard(
                                              icon: Icons.person,
                                              label: 'Membres Total',
                                              value: state.teams
                                                  .fold<int>(
                                                    0,
                                                    (sum, team) =>
                                                        sum + team.members.length,
                                                  )
                                                  .toString(),
                                              iconColor: AppTheme.successColor,
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: StatCard(
                                              icon: Icons.supervisor_account,
                                              label: 'Managers',
                                              value: state.teams.length.toString(),
                                              iconColor: AppTheme.accentColor,
                                            ),
                                          ),
                                        ],
                                      ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final team = state.teams[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: TeamCard(
                                team: team,
                                onTap: () => _showTeamDetails(team),
                              ),
                            );
                          },
                          childCount: state.teams.length,
                        ),
                      ),
                    ),
                    const SliverPadding(
                      padding: EdgeInsets.only(bottom: 16),
                    ),
                  ],
                ),
              );
            }
            return const SizedBox.shrink();
          },
        );
      },
    );
  }
}
