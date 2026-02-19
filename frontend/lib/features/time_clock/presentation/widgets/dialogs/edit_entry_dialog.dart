import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../domain/entities/clock_entry.dart';

class EditEntryDialog extends StatefulWidget {
  final ClockEntry entry;
  final bool canEditTime;
  final Future<void> Function(DateTime? newTimestamp, String? newNote) onSave;

  const EditEntryDialog({
    super.key,
    required this.entry,
    required this.onSave,
    this.canEditTime = true,
  });

  @override
  State<EditEntryDialog> createState() => _EditEntryDialogState();
}

class _EditEntryDialogState extends State<EditEntryDialog> {
  late TextEditingController _noteController;
  late TextEditingController _dateController;
  late TextEditingController _timeController;
  
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  
  bool _isLoading = false;
  bool _dateChanged = false; 

  @override
  void initState() {
    super.initState();
    final localTime = widget.entry.timestamp.toLocal();
    _selectedDate = DateTime(localTime.year, localTime.month, localTime.day);
    _selectedTime = TimeOfDay.fromDateTime(localTime);

    _noteController = TextEditingController(text: widget.entry.note);
    _dateController = TextEditingController(
      text: DateFormat('dd/MM/yyyy').format(_selectedDate),
    );
    _timeController = TextEditingController(
      text: _formatTime(_selectedTime),
    );
  }

  String _formatTime(TimeOfDay time) {
    final now = DateTime.now();
    final dt = DateTime(now.year, now.month, now.day, time.hour, time.minute);
    return DateFormat('HH:mm').format(dt);
  }


  Future<void> _pickDate() async {
    if (!widget.canEditTime) return;
    final newDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );

    if (newDate != null) {
      setState(() {
        _selectedDate = newDate;
        _dateController.text = DateFormat('dd/MM/yyyy').format(newDate);
        _dateChanged = true;
      });
    }
  }

  Future<void> _pickTime() async {
    if (!widget.canEditTime) return;
    final newTime = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );

    if (newTime != null) {
      setState(() {
        _selectedTime = newTime;
        _timeController.text = _formatTime(newTime);
        _dateChanged = true;
      });
    }
  }

  Future<void> _handleSave() async {
    setState(() => _isLoading = true);
    try {
      DateTime? timestampToSend;

      if (_dateChanged) {
        timestampToSend = DateTime(
          _selectedDate.year,
          _selectedDate.month,
          _selectedDate.day,
          _selectedTime.hour,
          _selectedTime.minute,
        );
      } else {
        timestampToSend = null;
      }

      await widget.onSave(timestampToSend, _noteController.text);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Modification enregistrée'),
            backgroundColor: AppTheme.successColor,
            duration: Duration(milliseconds: 800),
          ),
        );
        
        await Future.delayed(const Duration(milliseconds: 300));
        
        if (mounted) Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: AppTheme.errorColor),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
            children: [
            Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                color: widget.entry.type == ClockType.clockIn 
                    ? AppTheme.successColor.withOpacity(0.1)
                    : AppTheme.errorColor.withOpacity(0.1),
                shape: BoxShape.circle,
                ),
                child: Icon(
                widget.entry.type == ClockType.clockIn ? Icons.login : Icons.logout,
                color: widget.entry.type == ClockType.clockIn ? AppTheme.successColor : AppTheme.errorColor,
                size: 20,
                ),
            ),
            const SizedBox(width: 12),
            Text(
                widget.entry.type == ClockType.clockIn ? 'Modifier Entrée' : 'Modifier Sortie',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            ],
        ),
        content: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
                if (widget.canEditTime) ...[
                const Text("Date et Heure", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: 8),
                Row(
                    children: [
                    Expanded(
                        flex: 3,
                        child: TextField(
                        controller: _dateController,
                        readOnly: true,
                        onTap: _pickDate,
                        decoration: InputDecoration(
                            hintText: 'JJ/MM/AAAA',
                            prefixIcon: const Icon(Icons.calendar_today_rounded, size: 20),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        ),
                        ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                        flex: 2,
                        child: TextField(
                        controller: _timeController,
                        readOnly: true,
                        onTap: _pickTime,
                        decoration: InputDecoration(
                            hintText: 'HH:MM',
                            prefixIcon: const Icon(Icons.access_time_rounded, size: 20),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        ),
                        ),
                    ),
                    ],
                ),
                const SizedBox(height: 16),
                ] else 
                Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: Row(
                    children: [
                        const Icon(Icons.lock_clock, color: Colors.grey, size: 20),
                        const SizedBox(width: 12),
                        Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            Text(
                            "Date: ${DateFormat('dd/MM/yyyy').format(_selectedDate)}",
                            style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
                            ),
                            Text(
                            "Heure: ${_formatTime(_selectedTime)}",
                            style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
                            ),
                        ],
                        ),
                    ],
                    ),
                ),

                const SizedBox(height: 16),
                
                const Text("Note / Justificatif", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: 8),
                TextField(
                controller: _noteController,
                decoration: InputDecoration(
                    hintText: 'Ajouter une note...',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
                maxLines: 3,
                ),
            ],
            ),
        ),
        actions: [
            TextButton(
            onPressed: _isLoading ? null : () => Navigator.of(context).pop(false),
            child: const Text('Annuler', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
            onPressed: _isLoading ? null : _handleSave,
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: _isLoading 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) 
                : const Text('Enregistrer'),
            ),
        ],
    );
  }
}