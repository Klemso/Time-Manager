import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../features/authentication/bloc/auth_bloc.dart';
import '../../../features/authentication/bloc/auth_state.dart';
import '../app_routes.dart';

enum RouteGuardCheck { allowed, redirectLogin, redirectHome }

class RouteGuard {
  static RouteGuardCheck check(BuildContext context, String targetRoute) {
    final authState = context.read<AuthBloc>().state;

    if (!authState.isAuthenticated && targetRoute != AppRoutes.login) {
      return RouteGuardCheck.redirectLogin;
    }

    if (authState.isAuthenticated && targetRoute == AppRoutes.login) {
      return RouteGuardCheck.redirectHome;
    }

    if (authState.isAuthenticated) {
      if (targetRoute.startsWith('/admin-management') &&
          !authState.isSuperuser &&
          !authState.isAdmin) {
        return RouteGuardCheck.redirectHome;
      }

      if (targetRoute == AppRoutes.teamKpi) {
        return RouteGuardCheck.allowed;
      }
    }

    return RouteGuardCheck.allowed;
  }
}
