import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../features/authentication/bloc/auth_bloc.dart';
import '../../features/authentication/bloc/auth_event.dart';
import '../../features/authentication/screens/login_screen.dart';
import '../../features/user_management/widgets/user_management_dialog.dart';
import '../../features/kpi/bloc/team_kpi_bloc.dart';
import '../../features/kpi/bloc/team_kpi_event.dart';
import '../../features/kpi/bloc/personal_kpi_bloc.dart';
import '../../features/kpi/bloc/personal_kpi_event.dart';
import '../../features/team_management/bloc/team_management_bloc.dart';
import '../../features/time_clock/presentation/bloc/clock_history/clock_history_bloc.dart';
import '../../features/time_clock/presentation/bloc/clock_history/clock_history_event.dart';

class AppBarActions extends StatelessWidget {
  const AppBarActions({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.settings_outlined),
          tooltip: 'Paramètres',
          onPressed: () {
            showDialog(
              context: context,
              builder: (BuildContext dialogContext) =>
                  const UserManagementDialog(),
            );
          },
        ),
        IconButton(
          icon: const Icon(Icons.logout_rounded),
          tooltip: 'Déconnexion',
          onPressed: () {
            // Réinitialiser tous les BLoCs avant la déconnexion
            context.read<TeamKpiBloc>().add(const ResetTeamKpi());
            context.read<PersonalKpiBloc>().add(const ResetPersonalKpi());
            context.read<TeamManagementBloc>().add(ResetTeamManagement());
            context.read<ClockHistoryBloc>().add(const ResetClockHistory());

            context.read<AuthBloc>().add(LogoutRequested());

            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
            );
          },
        ),
      ],
    );
  }
}
