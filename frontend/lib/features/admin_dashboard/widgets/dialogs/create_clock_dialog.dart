import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/models/user.dart';
import '../../../../core/theme/app_theme.dart';
import '../../bloc/admin_dashboard_bloc.dart';
import '../../bloc/admin_dashboard_event.dart';
import '../../../../core/widgets/clock_form.dart';

class CreateClockDialog extends StatelessWidget {
  final User user;
  final GlobalKey<ClockFormState> _formKey = GlobalKey<ClockFormState>();

  CreateClockDialog({
    Key? key,
    required this.user,
  }) : super(key: key);

  void _handleCreate(BuildContext context) {
    final data = _formKey.currentState!.data;

    context.read<AdminDashboardBloc>().add(
          CreateClockEntry(
            userId: user.id,
            timestamp: data.timestamp,
            type: data.type,
            note: data.note,
          ),
        );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ajouter un pointage'),
      content: SizedBox(
        width: 350,
        child: ClockForm(
          key: _formKey,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: () => _handleCreate(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryColor,
            foregroundColor: Colors.white,
          ),
          child: const Text('Créer'),
        ),
      ],
    );
  }
}