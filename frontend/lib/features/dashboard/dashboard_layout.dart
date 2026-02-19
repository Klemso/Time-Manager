import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_bar_actions.dart';

import '../authentication/bloc/auth_bloc.dart';
import '../authentication/bloc/auth_state.dart';

import '../time_clock/presentation/bloc/clock_action/clock_action_bloc.dart';
import '../time_clock/presentation/bloc/clock_action/clock_action_state.dart';


import '../../core/routes/app_routes.dart';

class DashboardLayout extends StatefulWidget {
  final Widget? currentContent; 
  final int currentSelectedIndex;

  const DashboardLayout(
      {super.key, this.currentContent, this.currentSelectedIndex = 2});

  @override
  State<DashboardLayout> createState() => _DashboardLayoutState();
}

class _DashboardLayoutState extends State<DashboardLayout> {
  late String _lastPermissionsKey;

  @override
  void initState() {
    super.initState();
    _lastPermissionsKey = '';
  }

  void _navigateTo(String route) {
    Navigator.of(context).pushReplacementNamed(route);
  }

  List<Widget> _buildMenuItems(BuildContext context, AuthState authState) {
    final items = <Widget>[];
    final theme = Theme.of(context);
    final currentRoute = ModalRoute.of(context)?.settings.name ?? '/';

    if (authState.isSuperuser || authState.isAdmin) {
      final bool isAdminActive = currentRoute.startsWith('/admin-management');

      items.add(
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            key: const PageStorageKey('admin_menu'),
            initiallyExpanded: true,
            leading: Icon(
              Icons.admin_panel_settings_rounded,
              color: isAdminActive
                  ? AppTheme.primaryColor
                  : AppTheme.textSecondary,
              size: 22,
            ),
            title: Text(
              'Administration',
              style: theme.textTheme.titleMedium?.copyWith(
                color: isAdminActive
                    ? AppTheme.primaryColor
                    : AppTheme.textPrimary,
                fontWeight: isAdminActive ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            childrenPadding: EdgeInsets.zero,
            children: [
              _buildMenuItemWithRoute(
                context: context,
                icon: Icons.dashboard_rounded,
                label: 'Vue d\'ensemble',
                route: AppRoutes.adminGlobal,
                currentRoute: currentRoute,
                isSubItem: true,
              ),
              _buildMenuItemWithRoute(
                context: context,
                icon: Icons.people_alt_outlined,
                label: 'Utilisateurs',
                route: AppRoutes.adminUsers,
                currentRoute: currentRoute,
                isSubItem: true,
              ),
              _buildMenuItemWithRoute(
                context: context,
                icon: Icons.groups_outlined,
                label: 'Équipes',
                route: AppRoutes.adminTeams,
                currentRoute: currentRoute,
                isSubItem: true,
              ),
            ],
          ),
        ),
      );
      items.add(const SizedBox(height: 4));
    }

    items.add(
      _buildMenuItemWithRoute(
        context: context,
        icon: Icons.home_rounded,
        label: 'Accueil',
        route: AppRoutes.home,
        currentRoute: currentRoute,
      ),
    );
    items.add(const SizedBox(height: 4));

    items.add(
      _buildMenuItemWithRoute(
        context: context,
        icon: Icons.person_rounded,
        label: 'Mes KPI',
        route: AppRoutes.myKpi,
        currentRoute: currentRoute,
      ),
    );

    if (authState.isManager || authState.isEmployee) {
      items.add(const SizedBox(height: 4));

      items.add(
        _buildMenuItemWithRoute(
          context: context,
          icon: Icons.group_rounded,
          label: 'KPI Équipe',
          route: AppRoutes.teamKpi,
          currentRoute: currentRoute,
        ),
      );
    }

    return items;
  }

  Widget _buildMenuItemWithRoute({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String route,
    required String currentRoute,
    bool isSubItem = false,
  }) {
    final theme = Theme.of(context);
    final isSelected = currentRoute == route ||
        (route == AppRoutes.home && currentRoute == '/');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _navigateTo(route),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: isSubItem
              ? const EdgeInsets.only(left: 52, right: 16, top: 10, bottom: 10)
              : const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? AppTheme.primaryColor.withOpacity(0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color:
                    isSelected ? AppTheme.primaryColor : AppTheme.textSecondary,
                size: isSubItem ? 20 : 22,
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: (isSubItem
                        ? theme.textTheme.bodyMedium
                        : theme.textTheme.titleMedium)
                    ?.copyWith(
                  color:
                      isSelected ? AppTheme.primaryColor : AppTheme.textPrimary,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        if (!authState.isAuthenticated) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        final currentPermissionsKey =
            '${authState.isSuperuser}-${authState.isManager}';
        if (_lastPermissionsKey != currentPermissionsKey) {
          _lastPermissionsKey = currentPermissionsKey;
        }

        return Scaffold(
          backgroundColor: AppTheme.backgroundColor,
          body: Row(
            children: [
              _buildSidebar(context),
              Expanded(
                child: Column(
                  children: [
                    _buildTopAppBar(context),
                    Expanded(
                      child: widget.currentContent ?? const SizedBox(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSidebar(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: 260,
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        border: Border(
          right: BorderSide(color: AppTheme.dividerColor, width: 1),
        ),
      ),
      child: Column(
        children: [
          Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppTheme.dividerColor, width: 1),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.access_time_rounded,
                    color: AppTheme.primaryColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Time Manager',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: BlocBuilder<AuthBloc, AuthState>(
              builder: (context, authState) {
                return ListView(
                  padding:
                      const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                  children: _buildMenuItems(context, authState),
                );
              },
            ),
          ),

          BlocBuilder<AuthBloc, AuthState>(
            builder: (context, authState) {
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: AppTheme.dividerColor, width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppTheme.primaryColor.withOpacity(0.12),
                      child: Text(
                        authState.user?.firstName
                                .substring(0, 1)
                                .toUpperCase() ??
                            'U',
                        style: const TextStyle(
                          color: AppTheme.primaryColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  authState.user?.fullName ?? 'User',
                                  style: theme.textTheme.titleSmall,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),

                              BlocBuilder<ClockActionBloc, ClockActionState>(
                                builder: (context, state) {
                                  final isClockedIn = state is ClockActionLoaded
                                      ? state.isClockedIn
                                      : false;

                                  return Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isClockedIn
                                          ? Colors.green
                                          : Colors.grey,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                          Text(
                            authState.user?.role.displayName ?? 'Employee',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTopAppBar(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        border: Border(
          bottom: BorderSide(color: AppTheme.dividerColor, width: 1),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _getAppBarTitle(context),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 16),
          const AppBarActions(),
        ],
      ),
    );
  }

  String _getAppBarTitle(BuildContext context) {
    final String? currentRoute = ModalRoute.of(context)?.settings.name;

    if (currentRoute == null) return 'Dashboard';

    if (currentRoute.startsWith(AppRoutes.adminGlobal))
      return 'Vue d\'ensemble';
    if (currentRoute.startsWith(AppRoutes.adminUsers))
      return 'Gestion des utilisateurs';
    if (currentRoute.startsWith(AppRoutes.adminTeams))
      return 'Gestion des équipes';
    if (currentRoute.startsWith(AppRoutes.myKpi)) return 'Mes KPI';
    if (currentRoute.startsWith(AppRoutes.teamKpi)) return 'KPI Équipe';

    if (currentRoute == AppRoutes.home || currentRoute == '/') return 'Accueil';

    return 'Dashboard';
  }
}
