import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/theme/app_theme.dart';
import '../../core/routes/app_routes.dart';
import '../../core/widgets/app_bar_actions.dart';
import '../../core/models/user.dart';
import '../authentication/bloc/auth_bloc.dart';
import '../authentication/bloc/auth_state.dart';

class MobileLayout extends StatefulWidget {
  final Widget? currentContent;
  final String currentRoute;

  const MobileLayout({
    super.key,
    this.currentContent,
    this.currentRoute = AppRoutes.home,
  });

  @override
  State<MobileLayout> createState() => _MobileLayoutState();
}

class _MobileLayoutState extends State<MobileLayout> {
  String _getAppBarTitle(String route) {
    if (route == AppRoutes.home) return 'Accueil';

    if (route == AppRoutes.adminGlobal) return 'Administration';
    if (route == AppRoutes.adminUsers) return 'Gestion des utilisateurs';
    if (route == AppRoutes.adminTeams) return 'Gestion des équipes';

    if (route == AppRoutes.myKpi) return 'Mes KPI';
    if (route == AppRoutes.teamKpi) return 'KPI Équipe';

    return 'Time Manager';
  }

  bool _hasAdminAccess(AuthState authState) {
    return authState.isSuperuser || authState.user?.role == UserRole.admin;
  }

  void _onItemTapped(int index, AuthState authState) {
    if (_hasAdminAccess(authState) && index == 0) {
      _showAdminMenu(context);
      return;
    }

    String route = AppRoutes.home;

    if (_hasAdminAccess(authState)) {
      switch (index) {
        case 1:
          route = AppRoutes.home;
          break;
        case 2:
          route = AppRoutes.myKpi;
          break;
        case 3:
          route = AppRoutes.teamKpi;
          break;
      }
    } else if (authState.isManager || authState.isEmployee) {
      switch (index) {
        case 0:
          route = AppRoutes.home;
          break;
        case 1:
          route = AppRoutes.myKpi;
          break;
        case 2:
          route = AppRoutes.teamKpi;
          break;
      }
    }

    if (route != widget.currentRoute) {
      Navigator.of(context).pushReplacementNamed(route);
    }
  }

  int _calculateSelectedIndex(AuthState authState) {
    final route = widget.currentRoute;

    if (_hasAdminAccess(authState)) {
      if (route == AppRoutes.adminGlobal) return 0;
      if (route == AppRoutes.adminUsers) return 0;
      if (route == AppRoutes.adminTeams) return 0;
      if (route.startsWith('/management')) return 0;
      if (route == AppRoutes.home) return 1;
      if (route == AppRoutes.myKpi) return 2;
      return 1;
    } else if (authState.isManager || authState.isEmployee) {
      if (route == AppRoutes.home) return 0;
      if (route == AppRoutes.myKpi) return 1;
      if (route == AppRoutes.teamKpi) return 2;
      return 0;
    } else {
      if (route == AppRoutes.home) return 0;
      if (route == AppRoutes.myKpi) return 1;
      return 0;
    }
  }

  void _showAdminMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text('Administration',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard),
              title: const Text('Vue d\'ensemble'),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context)
                    .pushReplacementNamed(AppRoutes.adminGlobal);
              },
            ),
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Gestion Utilisateurs'),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context)
                    .pushReplacementNamed(AppRoutes.adminUsers);
              },
            ),
            ListTile(
              leading: const Icon(Icons.group),
              title: const Text('Gestion Équipes'),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context)
                    .pushReplacementNamed(AppRoutes.adminTeams);
              },
            ),
            const SizedBox(height: 16),
          ],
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

        final items = <BottomNavigationBarItem>[];

        if (_hasAdminAccess(authState)) {
          items.add(const BottomNavigationBarItem(
            icon: Icon(Icons.admin_panel_settings_outlined),
            activeIcon: Icon(Icons.admin_panel_settings_rounded),
            label: 'Admin',
          ));
        }

        items.addAll([
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Accueil',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Mes KPI',
          ),
        ]);

        if (authState.isManager || authState.isEmployee || _hasAdminAccess(authState)) {
          items.add(
            const BottomNavigationBarItem(
              icon: Icon(Icons.group_outlined),
              activeIcon: Icon(Icons.group_rounded),
              label: 'KPI Équipe',
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(_getAppBarTitle(widget.currentRoute)),
            backgroundColor: AppTheme.backgroundColor,
            foregroundColor: AppTheme.textPrimary,
            elevation: 0,
            automaticallyImplyLeading: false,
            actions: const [
              AppBarActions(),
              SizedBox(width: 8),
            ],
          ),
          body: widget.currentContent ?? const SizedBox(),
          bottomNavigationBar: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            currentIndex: _calculateSelectedIndex(authState),
            onTap: (index) => _onItemTapped(index, authState),
            selectedItemColor: AppTheme.primaryColor,
            unselectedItemColor: AppTheme.textSecondary,
            selectedLabelStyle:
                const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
            unselectedLabelStyle: const TextStyle(fontSize: 11),
            items: items,
          ),
        );
      },
    );
  }
}
