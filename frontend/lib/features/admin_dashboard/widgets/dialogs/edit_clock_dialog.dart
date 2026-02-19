import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/models/models.dart';
import '../../../../core/theme/app_theme.dart';
import '../../bloc/admin_dashboard_bloc.dart';
import '../../bloc/admin_dashboard_event.dart';
import '../../../../core/widgets/clock_form.dart';

class EditClockDialog extends StatelessWidget {
  final ClockEntry clock;
  final GlobalKey<ClockFormState> _formKey = GlobalKey<ClockFormState>();

  EditClockDialog({
    Key? key,
    required this.clock,
  }) : super(key: key);

  void _handleSave(BuildContext context) {
    final data = _formKey.currentState!.data;

    context.read<AdminDashboardBloc>().add(
          UpdateClockEntry(
            clockId: clock.id,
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
      title: const Text('Modifier le pointage'),
      content: SizedBox(
        width: 350,
        child: ClockForm(
          key: _formKey,
          initialDate: clock.timestamp.toLocal(),
          initialTime: TimeOfDay.fromDateTime(clock.timestamp.toLocal()),
          initialType: clock.type,
          initialNote: clock.note,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: () => _handleSave(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryColor,
            foregroundColor: Colors.white,
          ),
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}