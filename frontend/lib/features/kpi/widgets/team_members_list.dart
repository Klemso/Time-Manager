import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/status_badge.dart';
import '../models/team_kpi.dart';

class TeamMembersList extends StatelessWidget {
  final List<MemberKpi> members;
  final void Function(MemberKpi)? onMemberTap;
  final VoidCallback? onAddMember;
  final bool showLateness;

  const TeamMembersList({
    super.key,
    required this.members,
    this.onMemberTap,
    this.onAddMember,
    this.showLateness = true,
  });

  @override
  Widget build(BuildContext context) {
    final showActions = onMemberTap != null;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Membres de l\'équipe',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                ),
                if (onAddMember != null)
                  IconButton(
                    icon: const Icon(Icons.add_circle,
                        color: AppTheme.primaryColor),
                    onPressed: onAddMember,
                    tooltip: 'Ajouter un membre',
                  ),
              ],
            ),
          ),
          if (members.isEmpty)
            _buildEmptyState(context)
          else
            LayoutBuilder(builder: (context, constraints) {
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: constraints.maxWidth),
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(Colors.grey[50]),
                    dataRowMinHeight: 60,
                    dataRowMaxHeight: 72,
                    columnSpacing: 24,
                    horizontalMargin: 24,
                    columns: [
                      const DataColumn(
                          label: Text('Identité',
                              style: TextStyle(fontWeight: FontWeight.w600))),
                      const DataColumn(
                          label: Text('Heures',
                              style: TextStyle(fontWeight: FontWeight.w600))),
                      const DataColumn(
                          label: Text('Pointages',
                              style: TextStyle(fontWeight: FontWeight.w600))),
                      if (showLateness)
                        const DataColumn(
                            label: Text('Taux retard',
                                style: TextStyle(fontWeight: FontWeight.w600))),
                      const DataColumn(
                          label: Text('Statut',
                              style: TextStyle(fontWeight: FontWeight.w600))),
                      if (showActions)
                        const DataColumn(
                            label: Text('Actions',
                                style: TextStyle(fontWeight: FontWeight.w600))),
                    ],
                    rows: members
                        .map((member) =>
                            _buildMemberRow(context, member, showActions))
                        .toList(),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.groups_outlined, size: 48, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'Aucun membre dans cette équipe',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  DataRow _buildMemberRow(
      BuildContext context, MemberKpi member, bool showActions) {
    final isActive = (member.entriesCount % 2) == 1;
    final initials =
        member.username.isNotEmpty ? member.username[0].toUpperCase() : '?';
    final displayName =
        (member.firstName.isNotEmpty || member.lastName.isNotEmpty)
            ? '${member.firstName} ${member.lastName}'
            : member.username;

    /* Logic: 0-5% Green, >5% Red */
    final isGoodRate = member.latenessRate <= 5.0;
    final rateColor = isGoodRate ? Colors.green : Colors.red;

    return DataRow(
      cells: [
        DataCell(
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    displayName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                  if (member.email.isNotEmpty)
                    Text(
                      member.email,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        DataCell(
          member.totalHours > 0
              ? Text(
                  '${member.totalHours.toStringAsFixed(1)}h',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                )
              : const SizedBox(),
        ),
        DataCell(
          member.entriesCount > 0
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${member.entriesCount}',
                    style: TextStyle(
                      color: Colors.grey[800],
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                )
              : const SizedBox(),
        ),
        if (showLateness)
          DataCell(
            (member.latenessRate > 0 || member.entriesCount > 0)
                ? Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: rateColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${member.latenessRate.toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: rateColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  )
                : const SizedBox(),
          ),
        DataCell(StatusBadge(isActive: isActive)),
        if (showActions)
          DataCell(
            IconButton(
              icon: const Icon(Icons.visibility_outlined, size: 20),
              color: AppTheme.primaryColor,
              tooltip: 'Voir détails',
              onPressed:
                  onMemberTap != null ? () => onMemberTap!(member) : null,
            ),
          ),
      ],
    );
  }
}
