import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/models/user.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../admin_dashboard/bloc/admin_dashboard_bloc.dart';
import '../../../admin_dashboard/bloc/admin_dashboard_event.dart';

class ConfirmDeleteDialog extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback onConfirm;
  final bool isDangerous;

  const ConfirmDeleteDialog({
    Key? key,
    required this.title,
    required this.message,
    required this.onConfirm,
    this.isDangerous = false,
  }) : super(key: key);

  static void showDeleteUser(BuildContext context, User user) {
    showDialog(
      context: context,
      builder: (context) => ConfirmDeleteDialog(
        title: 'Supprimer définitivement',
        message: 'Êtes-vous sûr de vouloir supprimer définitivement ${user.fullName} ?\n\n'
            'Cette action est IRRÉVERSIBLE et supprimera :\n'
            '• Tous les pointages de l\'utilisateur\n'
            '• Toutes les données associées\n'
            '• L\'accès au compte',
        isDangerous: true,
        onConfirm: () {
          context.read<AdminDashboardBloc>().add(DeleteUser(userId: user.id));
        },
      ),
    );
  }

  static void showDeleteClock(
    BuildContext context,
    String clockId,
    String dateLabel,
  ) {
    showDialog(
      context: context,
      builder: (context) => ConfirmDeleteDialog(
        title: 'Supprimer le pointage',
        message: 'Êtes-vous sûr de vouloir supprimer ce pointage du $dateLabel ?',
        isDangerous: true,
        onConfirm: () {
          context.read<AdminDashboardBloc>().add(DeleteClockEntry(clockId: clockId));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          if (isDangerous)
            const Icon(Icons.warning, color: AppTheme.errorColor)
          else
            const Icon(Icons.info),
          const SizedBox(width: 8),
          Text(title),
        ],
      ),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: () {
            onConfirm();
            Navigator.pop(context);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: isDangerous ? AppTheme.errorColor : AppTheme.primaryColor,
            foregroundColor: Colors.white,
          ),
          child: Text(isDangerous ? 'Supprimer définitivement' : 'Confirmer'),
        ),
      ],
    );
  }
}