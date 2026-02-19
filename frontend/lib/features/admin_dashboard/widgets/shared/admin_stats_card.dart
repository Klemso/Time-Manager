import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

class AdminStatsCard extends StatelessWidget {
  final String title;
  final Map<String, String> stats;
  final EdgeInsets? padding;

  const AdminStatsCard({
    Key? key,
    required this.title,
    required this.stats,
    this.padding,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: padding ?? const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ...stats.entries.map((entry) => Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: _buildStatRow(entry.key, entry.value),
              )),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    final barColor = _getColorForLabel(label);
    final isProductivity = label.toLowerCase().contains('productivité') ||
        label.toLowerCase().contains('taux de présence');

    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: barColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Row(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey[700],
                ),
              ),
              if (isProductivity) ...[
                const SizedBox(width: 4),
                Tooltip(
                  message:
                      'Calcul : (Heures travaillées / Heures attendues) × 100\nCalcul basé sur une base de 35h par semaine',
                  triggerMode: TooltipTriggerMode.tap,
                  child: Icon(
                    Icons.info_outline,
                    size: 16,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ],
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: barColor,
          ),
        ),
      ],
    );
  }

  Color _getColorForLabel(String label) {
    final lowerLabel = label.toLowerCase();
    if (lowerLabel.contains('productivité') ||
        lowerLabel.contains('taux de présence')) {
      return Colors.purple;
    } else if (lowerLabel.contains('moyenne')) {
      return Colors.orange;
    } else if (lowerLabel.contains('heures') || lowerLabel.contains('total')) {
      return Colors.green;
    } else if (lowerLabel.contains('actif') ||
        lowerLabel.contains('jours') ||
        lowerLabel.contains('membres')) {
      return Colors.blue;
    }
    return AppTheme.primaryColor;
  }
}
