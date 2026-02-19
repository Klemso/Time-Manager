import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final bool isActive;
  final bool compact;

  const StatusBadge({
    super.key,
    required this.isActive,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: isActive
            ? AppTheme.successColor.withOpacity(0.12)
            : AppTheme.textDisabled.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isActive ? Icons.check_circle : Icons.cancel,
            size: compact ? 14 : 16,
            color: isActive ? AppTheme.successColor : AppTheme.textDisabled,
          ),
          SizedBox(width: compact ? 4 : 6),
          Text(
            isActive ? 'En service' : 'Hors service',
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w600,
              color: isActive ? AppTheme.successColor : AppTheme.textDisabled,
            ),
          ),
        ],
      ),
    );
  }
}
