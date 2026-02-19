import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/models/team.dart';
import '../../../../core/models/user.dart';

class TeamMembersList extends StatelessWidget {
  final Team team;
  final VoidCallback? onAddMembers;
  final Function(Team, TeamMember)? onRemoveMember;
  final Color Function(UserRole role)? getColorForRole;
  final Map<String, bool>? membersOnlineStatus;

  const TeamMembersList({
    Key? key,
    required this.team,
    this.onAddMembers,
    this.onRemoveMember,
    this.getColorForRole,
    this.membersOnlineStatus,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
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
                if (onAddMembers != null)
                  ElevatedButton.icon(
                    onPressed: onAddMembers,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Ajouter'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          if (team.members.isEmpty)
            _buildEmptyState()
          else
            LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: constraints.maxWidth),
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(Colors.grey[50]),
                      dataRowMinHeight: 60,
                      dataRowMaxHeight: 72,
                      columnSpacing: 40,
                      horizontalMargin: 24,
                      columns: const [
                        DataColumn(label: Text('Identité', style: TextStyle(fontWeight: FontWeight.w600))),
                        DataColumn(label: Text('Rôle Système', style: TextStyle(fontWeight: FontWeight.w600))),
                        DataColumn(label: Text('Statut', style: TextStyle(fontWeight: FontWeight.w600))),
                        DataColumn(label: Text('Actions', style: TextStyle(fontWeight: FontWeight.w600))),
                      ],
                      rows: team.members.map((member) => _buildMemberRow(context, member)).toList(),
                    ),
                  ),
                );
              }
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.groups_outlined, size: 48, color: Colors.grey[300]),
            const SizedBox(height: 12),
            Text(
              'Aucun membre dans cette équipe',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  DataRow _buildMemberRow(BuildContext context, TeamMember member) {
    final isTeamReferent = (team.managerId != null && team.managerId == member.user.id) ||
        (team.manager != null && team.manager!.id == member.user.id);

    final roleColor = getColorForRole?.call(member.user.role) ??
        (member.user.role == UserRole.manager ? AppTheme.secondaryColor : AppTheme.primaryColor);

    final isClockedIn = membersOnlineStatus?[member.user.id] ?? false;

    return DataRow(
      color: isTeamReferent ? WidgetStateProperty.all(Colors.amber.withOpacity(0.05)) : null,
      cells: [
        DataCell(
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: isTeamReferent
                    ? BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.amber, width: 2),
                      )
                    : null,
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: roleColor.withOpacity(0.1),
                  child: Text(
                    (member.user.firstName.isNotEmpty ? member.user.firstName[0] : '?').toUpperCase(),
                    style: TextStyle(color: roleColor, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Text(
                        member.user.fullName,
                        style: TextStyle(
                          fontWeight: isTeamReferent ? FontWeight.bold : FontWeight.w600,
                          fontSize: 14,
                          color: isTeamReferent ? Colors.black87 : null,
                        ),
                      ),
                      if (isTeamReferent) ...[
                        const SizedBox(width: 6),
                        Tooltip(
                          message: "Manager Référent de l'équipe",
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: Colors.amber.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Icon(Icons.star, size: 14, color: Colors.amber),
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    member.user.email,
                    style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ],
          ),
        ),

        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: roleColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: roleColor.withOpacity(0.2)),
            ),
            child: Text(
              member.user.role.displayName,
              style: TextStyle(
                color: roleColor,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),

        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isClockedIn ? AppTheme.successColor : Colors.grey[400],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                isClockedIn ? 'En service' : 'Hors service',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isClockedIn ? FontWeight.w500 : FontWeight.normal,
                  color: isClockedIn ? AppTheme.textPrimary : AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),

        DataCell(
          onRemoveMember != null
              ? IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20, color: AppTheme.textSecondary),
                  onPressed: isTeamReferent 
                      ? null
                      : () => onRemoveMember?.call(team, member),
                  tooltip: isTeamReferent 
                      ? 'Le référent ne peut pas être retiré ici' 
                      : 'Retirer de l\'équipe',
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}