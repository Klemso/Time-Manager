import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class ClockFormData {
  final DateTime date;
  final TimeOfDay time;
  final ClockType type;
  final String note;

  ClockFormData({
    required this.date,
    required this.time,
    required this.type,
    required this.note,
  });

  DateTime get timestamp {
    final localDateTime = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    return localDateTime.toUtc();
  }
}

class ClockForm extends StatefulWidget {
  final DateTime? initialDate;
  final TimeOfDay? initialTime;
  final ClockType initialType;
  final String? initialNote;

  const ClockForm({
    Key? key,
    this.initialDate,
    this.initialTime,
    this.initialType = ClockType.clockIn,
    this.initialNote,
  }) : super(key: key);

  @override
  State<ClockForm> createState() => ClockFormState();
}

class ClockFormState extends State<ClockForm> {
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  late ClockType _selectedType;
  late TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate ?? DateTime.now();
    _selectedTime = widget.initialTime ?? TimeOfDay.now();
    _selectedType = widget.initialType;
    _noteController = TextEditingController(text: widget.initialNote ?? '');
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  ClockFormData get data => ClockFormData(
        date: _selectedDate,
        time: _selectedTime,
        type: _selectedType,
        note: _noteController.text,
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          leading: const Icon(Icons.calendar_today),
          title: Text(DateFormat('dd/MM/yyyy').format(_selectedDate)),
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: _selectedDate,
              firstDate: DateTime(2020),
              lastDate: DateTime.now().add(const Duration(days: 365)),
            );
            if (date != null) {
              setState(() => _selectedDate = date);
            }
          },
        ),
        ListTile(
          leading: const Icon(Icons.access_time),
          title: Text(_selectedTime.format(context)),
          onTap: () async {
            final time = await showTimePicker(
              context: context,
              initialTime: _selectedTime,
            );
            if (time != null) {
              setState(() => _selectedTime = time);
            }
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<ClockType>(
          value: _selectedType,
          decoration: const InputDecoration(
            labelText: 'Type',
            border: OutlineInputBorder(),
          ),
          items: ClockType.values.map((type) {
            return DropdownMenuItem(
              value: type,
              child: Row(
                children: [
                  Icon(
                    type == ClockType.clockIn ? Icons.login : Icons.logout,
                    size: 18,
                    color: type == ClockType.clockIn
                        ? AppTheme.secondaryColor
                        : AppTheme.errorColor,
                  ),
                  const SizedBox(width: 8),
                  Text(type == ClockType.clockIn ? 'Arrivée' : 'Départ'),
                ],
              ),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() => _selectedType = value);
            }
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _noteController,
          decoration: const InputDecoration(
            labelText: 'Note (optionnel)',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
        ),
      ],
    );
  }
}