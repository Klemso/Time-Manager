import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'app_routes.dart';
import 'middleware/route_guard.dart';

import '../../core/layout/responsive_wrapper.dart';
import '../../features/dashboard/dashboard_layout.dart';
import '../../features/dashboard/mobile_layout.dart';
import '../../features/authentication/screens/login_screen.dart';
import '../../features/time_clock/presentation/screens/home_screen.dart';
import '../../features/kpi/screens/personal_kpi_screen.dart';
import '../../features/kpi/screens/team_kpi_screen.dart';
import '../../features/team_management/screens/team_list_screen.dart';
import '../../features/admin_dashboard/screens/user_management_admin_screen.dart';
import '../../features/admin_dashboard/screens/team_management_admin_screen.dart';
import '../../features/admin_dashboard/screens/administration_screen.dart';

class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final name = settings.name ?? AppRoutes.home;

    Route<dynamic> buildRoute(Widget child, {bool fade = false}) {
      return PageRouteBuilder(
        settings: settings,
        pageBuilder: (context, animation, secondaryAnimation) => child,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          if (fade) {
             return FadeTransition(opacity: animation, child: child);
          }
          return child;
        },
      );
    }

    Widget buildPageContent(BuildContext context) {
       final guardCheck = RouteGuard.check(context, name);

        if (guardCheck == RouteGuardCheck.redirectLogin) {
          return const LoginScreen();
        }
        if (guardCheck == RouteGuardCheck.redirectHome) {
           return _buildDashboardRoute(
              context, const HomeScreen(), AppRoutes.home);
        }

        switch (name) {
          case AppRoutes.login:
            return const LoginScreen();

          case AppRoutes.home:
            return _buildDashboardRoute(
                context, const HomeScreen(), AppRoutes.home);

          case AppRoutes.myKpi:
            return _buildDashboardRoute(context, const PersonalKpiScreen(),
                AppRoutes.myKpi);

          case AppRoutes.teamKpi:
            return _buildDashboardRoute(context, const TeamKpiScreen(),
                AppRoutes.teamKpi);

          case AppRoutes.adminUsers:
            return _buildDashboardRoute(context, const UserManagementAdminScreen(),
                AppRoutes.adminUsers);

          case AppRoutes.adminTeams:
            return _buildDashboardRoute(context, const TeamManagementAdminScreen(),
                AppRoutes.adminTeams);

          case AppRoutes.adminGlobal:
            return _buildDashboardRoute(context, const GlobalStatsScreen(),
                AppRoutes.adminGlobal);

          default:
            return const Scaffold(body: Center(child: Text('Route not found')));
        }
    }

    return buildRoute(Builder(builder: (context) => buildPageContent(context)));
  }

  static Widget _buildDashboardRoute(
      BuildContext context, Widget child, String routeName) {
    return ResponsiveWrapper(
      desktop: DashboardLayout(
        currentContent: child,
        currentSelectedIndex: _getIndexForRoute(routeName),
      ),
      mobile: MobileLayout(
        currentContent: child,
        currentRoute: routeName,
      ),
    );
  }

  static int _getIndexForRoute(String route) {
    switch (route) {
      case AppRoutes.adminGlobal: return 0;
      case AppRoutes.adminUsers: return 1;
      case AppRoutes.adminTeams: return 2;
      case AppRoutes.home: return 3;
      case AppRoutes.myKpi: return 4;
      case AppRoutes.teamKpi: return 5;
      default: return 3;
    }
  }
}