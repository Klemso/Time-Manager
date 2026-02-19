import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/period_filter_bar.dart';

class KpiPeriodHeader extends StatefulWidget {
  final String initialPeriod;
  final Function(String period, DateTime date) onPeriodChanged;
  final VoidCallback onRefresh;
  final bool canGoNext;

  const KpiPeriodHeader({
    super.key,
    this.initialPeriod = 'week',
    required this.onPeriodChanged,
    required this.onRefresh,
    this.canGoNext = false,
  });

  @override
  State<KpiPeriodHeader> createState() => _KpiPeriodHeaderState();
}

class _KpiPeriodHeaderState extends State<KpiPeriodHeader> {
  late String _selectedPeriod;
  late DateTime _currentDate;

  @override
  void initState() {
    super.initState();
    _selectedPeriod = widget.initialPeriod;
    _currentDate = DateTime.now();
  }

  void _previousPeriod() {
    setState(() {
      if (_selectedPeriod == 'week') {
        _currentDate = _currentDate.subtract(const Duration(days: 7));
      } else {
        _currentDate = DateTime(_currentDate.year, _currentDate.month - 1);
      }
    });
    widget.onPeriodChanged(_selectedPeriod, _currentDate);
  }

  void _nextPeriod() {
    setState(() {
      if (_selectedPeriod == 'week') {
        _currentDate = _currentDate.add(const Duration(days: 7));
      } else {
        _currentDate = DateTime(_currentDate.year, _currentDate.month + 1);
      }
    });
    widget.onPeriodChanged(_selectedPeriod, _currentDate);
  }

  void _onPeriodTypeChanged(TimeRangeFilter filter) {
    final newPeriod = filter == TimeRangeFilter.week ? 'week' : 'month';
    if (newPeriod != _selectedPeriod) {
      setState(() {
        _selectedPeriod = newPeriod;
        _currentDate = DateTime.now();
      });
      widget.onPeriodChanged(newPeriod, _currentDate);
    }
  }

  String _getPeriodLabel() {
    if (_selectedPeriod == 'week') {
      final weekStart =
          _currentDate.subtract(Duration(days: _currentDate.weekday - 1));
      final weekEnd = weekStart.add(const Duration(days: 6));
      final startFormat =
          '${weekStart.day} ${_getMonthName(weekStart.month)}';
      final endFormat =
          '${weekEnd.day} ${_getMonthName(weekEnd.month)} ${weekEnd.year}';
      return '$startFormat - $endFormat';
    } else {
      return '${_getMonthName(_currentDate.month)} ${_currentDate.year}';
    }
  }

  String _getMonthName(int month) {
    const months = [
      'jan.',
      'fév.',
      'mar.',
      'avr.',
      'mai',
      'juin',
      'juil.',
      'aoû.',
      'sep.',
      'oct.',
      'nov.',
      'déc.'
    ];
    return months[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.backgroundColor,
      child: PeriodFilterBar(
        timeFilter: _selectedPeriod == 'week'
            ? TimeRangeFilter.week
            : TimeRangeFilter.month,
        onTimeFilterChanged: _onPeriodTypeChanged,
        onPreviousPeriod: _previousPeriod,
        onNextPeriod: _nextPeriod,
        canGoNext: widget.canGoNext || _currentDate.isBefore(DateTime.now()),
        periodLabel: _getPeriodLabel(),
        onRefresh: widget.onRefresh,
      ),
    );
  }
}
