import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/models/team.dart';
import '../../../../core/models/models.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../user_management/repositories/user_management_repository.dart';
import '../../../team_management/repositories/team_repository.dart';
import '../../../team_management/widgets/create_edit_team_dialog.dart';
import '../../bloc/admin_dashboard_bloc.dart';
import '../../bloc/admin_dashboard_event.dart';

class TeamDialogs {
  static List<Widget> buildDialogActions(
    BuildContext context, {
    required VoidCallback onConfirm,
    String cancelLabel = 'Annuler',
    String confirmLabel = 'Confirmer',
    Color? confirmButtonColor,
  }) {
    return [
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: Text(cancelLabel),
      ),
      ElevatedButton(
        onPressed: onConfirm,
        style: ElevatedButton.styleFrom(
          backgroundColor: confirmButtonColor,
        ),
        child: Text(confirmLabel),
      ),
    ];
  }

  static void _executeIfConfirmed(
    BuildContext context,
    bool? confirmed,
    AdminDashboardEvent event,
  ) {
    if (confirmed == true && context.mounted) {
      context.read<AdminDashboardBloc>().add(event);
    }
  }

  static Future<void> showAddMembersDialog(
    BuildContext context,
    Team team,
    List<User> allUsers,
    List<Team> allTeams, {
    Future<void> Function(List<User> users)? onAdd,
  }) async {
    final nonMembers = allUsers.where((user) {
      // Si l'utilisateur est inactif, on l'exclut de la liste d'ajout
      if (!user.isActive) {
        return false;
      }

      if (user.role == UserRole.admin || user.isSuperuser) {
        return false;
      }

      return !team.members.any((m) => m.user.id == user.id);
    }).toList();

    if (nonMembers.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Tous les utilisateurs sont déjà membres de cette équipe')),
      );
      return;
    }

    final selectedUsers = <User>[];

    String? getCurrentTeamMemberName(String userId) {
      for (final t in allTeams) {
        if (t.id == team.id) continue;
        if (t.members.any((m) => m.user.id == userId)) return t.name;
      }
      return null;
    }

    String? getManagedTeamName(String userId) {
      for (final t in allTeams) {
        if (t.managerId == userId ||
            (t.manager != null && t.manager!.id == userId)) {
          return t.name;
        }
      }
      return null;
    }

    Color getRoleColor(UserRole role) {
      switch (role) {
        case UserRole.admin:
          return AppTheme.chartOrange;
        case UserRole.manager:
          return AppTheme.primaryColor;
        case UserRole.employee:
          return AppTheme.successColor;
      }
    }

    if (!context.mounted) return;

    await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Container(
            width: MediaQuery.of(context).size.width > 620
                ? 600
                : MediaQuery.of(context).size.width * 0.9,
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.85,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // En-tête
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.group_add,
                            color: AppTheme.primaryColor, size: 28),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Ajouter des membres',
                              style: TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${nonMembers.length} utilisateurs disponibles',
                              style: TextStyle(
                                  fontSize: 14, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),

                Flexible(
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: nonMembers.length,
                    separatorBuilder: (ctx, i) =>
                        const Divider(height: 1, indent: 80),
                    itemBuilder: (context, index) {
                      final user = nonMembers[index];
                      final currentTeamName = getCurrentTeamMemberName(user.id);
                      final managedTeamName = getManagedTeamName(user.id);
                      final isSelected = selectedUsers.contains(user);
                      final roleColor = getRoleColor(user.role);
                      final isReferentManager = managedTeamName != null;

                      return InkWell(
                        onTap: () {
                          setState(() {
                            if (isSelected) {
                              selectedUsers.remove(user);
                            } else {
                              selectedUsers.add(user);
                            }
                          });
                        },
                        child: Container(
                          color: isSelected
                              ? AppTheme.primaryColor.withOpacity(0.05)
                              : null,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 16),
                          child: Row(
                            children: [
                              Stack(
                                children: [
                                  CircleAvatar(
                                    radius: 24,
                                    backgroundColor: roleColor.withOpacity(0.1),
                                    child: Text(
                                      user.fullName.isNotEmpty
                                          ? user.fullName[0].toUpperCase()
                                          : '?',
                                      style: TextStyle(
                                        color: roleColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                  if (isReferentManager)
                                    Positioned(
                                      right: -2,
                                      bottom: -2,
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: const BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.star,
                                            size: 14,
                                            color: AppTheme.accentColor),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 8,
                                      children: [
                                        Text(
                                          user.fullName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 15,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: roleColor.withOpacity(0.1),
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            user.role.displayName,
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: roleColor,
                                            ),
                                          ),
                                        ),
                                        if (isReferentManager)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: AppTheme.accentColor
                                                  .withOpacity(0.1),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              border: Border.all(
                                                  color: AppTheme.accentColor
                                                      .withOpacity(0.3)),
                                            ),
                                            constraints: const BoxConstraints(
                                                maxWidth: 160),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(Icons.star,
                                                    size: 10,
                                                    color:
                                                        AppTheme.accentColor),
                                                const SizedBox(width: 4),
                                                Flexible(
                                                  child: Text(
                                                    'Référent : $managedTeamName',
                                                    style: const TextStyle(
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.bold,
                                                      color: Colors.brown,
                                                    ),
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          user.email,
                                          style: TextStyle(
                                              fontSize: 13,
                                              color: Colors.grey[600]),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        if (currentTeamName != null) ...[
                                          const SizedBox(height: 6),
                                          Row(
                                            children: [
                                              const Icon(Icons.groups,
                                                  size: 14,
                                                  color: AppTheme.accentColor),
                                              const SizedBox(width: 4),
                                              Flexible(
                                                child: Text(
                                                  'Membre de : $currentTeamName',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: AppTheme.accentColor,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected
                                        ? AppTheme.primaryColor
                                        : Colors.grey[300]!,
                                    width: 2,
                                  ),
                                  color: isSelected
                                      ? AppTheme.primaryColor
                                      : Colors.transparent,
                                ),
                                child: isSelected
                                    ? const Icon(Icons.check,
                                        size: 16, color: Colors.white)
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const Divider(height: 1),

                // Boutons d'action
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.grey[700],
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 16),
                        ),
                        child: const Text('Annuler'),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        onPressed: selectedUsers.isEmpty
                            ? null
                            : () => Navigator.pop(context, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 32, vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                        child: Text(
                          'Ajouter ${selectedUsers.isNotEmpty ? '(${selectedUsers.length})' : ''}',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (context.mounted && selectedUsers.isNotEmpty) {
      if (onAdd != null) {
        await onAdd(selectedUsers);
      } else {
        for (final user in selectedUsers) {
          context.read<AdminDashboardBloc>().add(
                AddMemberToTeam(teamId: team.id, userId: user.id),
              );
        }
      }
    }
  }

  static Future<void> showConfirmRemoveMember(
    BuildContext context,
    Team team,
    TeamMember member,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Retirer un membre'),
        content: Text(
            'Êtes-vous sûr de vouloir retirer ${member.user.fullName} de cette équipe ?'),
        actions: buildDialogActions(
          context,
          cancelLabel: 'Annuler',
          confirmLabel: 'Retirer',
          confirmButtonColor: AppTheme.errorColor,
          onConfirm: () => Navigator.pop(context, true),
        ),
      ),
    );

    if (confirmed == true && context.mounted) {
      context.read<AdminDashboardBloc>().add(
            RemoveMemberFromTeam(teamId: team.id, userId: member.user.id),
          );
    }
  }

  static Future<void> showEditTeamDialog(
    BuildContext context,
    Team team,
    List<Team> allTeams,
  ) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          _EditTeamDialogContent(team: team, allTeams: allTeams),
    );
  }

  static Future<void> showConfirmDeleteTeam(
      BuildContext context, Team team) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer l\'équipe'),
        content: Text('Supprimer ${team.name} ?'),
        actions: buildDialogActions(
          context,
          cancelLabel: 'Annuler',
          confirmLabel: 'Supprimer',
          confirmButtonColor: AppTheme.errorColor,
          onConfirm: () => Navigator.pop(context, true),
        ),
      ),
    );

    if (confirmed == true && context.mounted) {
      _executeIfConfirmed(
        context,
        confirmed,
        DeleteTeam(teamId: team.id),
      );
    }
  }
}

class _EditTeamDialogContent extends StatefulWidget {
  final Team team;
  final List<Team> allTeams;

  const _EditTeamDialogContent(
      {Key? key, required this.team, required this.allTeams})
      : super(key: key);

  @override
  _EditTeamDialogContentState createState() => _EditTeamDialogContentState();
}

class _EditTeamDialogContentState extends State<_EditTeamDialogContent> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  String? _selectedManagerId;
  List<User> _availableManagers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.team.name);
    _descriptionController =
        TextEditingController(text: widget.team.description);
    _selectedManagerId = widget.team.managerId ?? widget.team.manager?.id;
    _loadData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final repository = context.read<UserManagementRepository>();
      final result = await repository.getAllUsers();

      if (mounted) {
        setState(() {
          if (result is ApiSuccess<List<User>>) {
            _availableManagers = result.data.where((user) {
              if (user.role != UserRole.manager) return false;
              
              // On cache les managers inactifs, SAUF si c'est le manager actuel de l'équipe
              // (pour éviter de casser l'affichage si le manager actuel vient d'être désactivé)
              if (!user.isActive && user.id != widget.team.managerId) {
                return false;
              }
              
              if (user.id == widget.team.managerId) return true;
              if (widget.team.members.any((m) => m.user.id == user.id))
                return true;
              return false;
            }).toList();
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      context.read<AdminDashboardBloc>().add(
            UpdateTeam(
              teamId: widget.team.id,
              name: _nameController.text,
              description: _descriptionController.text,
              managerId: _selectedManagerId,
            ),
          );
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const AlertDialog(
        content: SizedBox(
          height: 100,
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return AlertDialog(
      title: const Text('Modifier l\'équipe'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Informations',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Nom de l\'équipe',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          value == null || value.isEmpty ? 'Requis' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.amber[200]!, width: 1.5),
                  color: Colors.amber[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.star,
                            color: AppTheme.accentColor, size: 20),
                        const SizedBox(width: 8),
                        const Text(
                          'Manager référent (Obligatoire)',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _selectedManagerId,
                      decoration: const InputDecoration(
                        labelText: 'Sélectionner un manager',
                        border: OutlineInputBorder(),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      items: _availableManagers
                          .map((user) => DropdownMenuItem(
                                value: user.id,
                                child: Text(
                                  '${user.fullName}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
                          .toList(),
                      onChanged: (value) {
                        setState(() => _selectedManagerId = value);
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Une équipe doit avoir un manager';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Si vous changez le manager, le nouveau manager sera automatiquement ajouté à l\'équipe.',
                      style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[700],
                          fontStyle: FontStyle.italic),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: TeamDialogs.buildDialogActions(
        context,
        cancelLabel: 'Annuler',
        confirmLabel: 'Enregistrer',
        onConfirm: _submit,
      ),
    );
  }
}
