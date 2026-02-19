import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../features/time_clock/domain/entities/clock_entry.dart';
import '../theme/app_theme.dart';
import 'standard_clock_card.dart';

class ClockHistoryList extends StatelessWidget {
  final List<ClockEntry> entries;
  final Function(ClockEntry)? onEdit;
  final Function(ClockEntry)? onDelete;
  final bool useSlivers;

  const ClockHistoryList({
    super.key,
    required this.entries,
    this.onEdit,
    this.onDelete,
    this.useSlivers = false,
  });

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<ClockEntry>>{};
    for (final entry in entries) {
      final localTime = entry.timestamp.toLocal();
      final dateKey = DateFormat('yyyy-MM-dd').format(localTime);
      grouped.putIfAbsent(dateKey, () => []).add(entry);
    }
    
    final sortedKeys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    if (useSlivers) {
      return SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) => _buildDaySection(context, sortedKeys[index], grouped[sortedKeys[index]]!),
          childCount: sortedKeys.length,
        ),
      );
    }

    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: sortedKeys.length,
      itemBuilder: (context, index) => _buildDaySection(context, sortedKeys[index], grouped[sortedKeys[index]]!),
    );
  }

  Widget _buildDaySection(BuildContext context, String dateKey, List<ClockEntry> dayEntries) {
    final date = DateTime.parse(dateKey);
    final now = DateTime.now();
    final isToday = date.year == now.year && date.month == now.month && date.day == now.day;
    
    dayEntries.sort((a, b) => a.timestamp.compareTo(a.timestamp));

    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              isToday ? "AUJOURD'HUI" : DateFormat('EEEE d MMMM', 'fr_FR').format(date).toUpperCase(),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.textSecondary,
                letterSpacing: 1.0,
              ),
            ),
          ),
          
          ...dayEntries.map((entry) => StandardClockCard(
            entry: entry,
            onEdit: onEdit != null ? () => onEdit!(entry) : null,
            onDelete: onDelete != null ? () => onDelete!(entry) : null,
          )).toList(),
        ],
      ),
    );
  }
}