import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/team.dart';
import '../../../core/models/user.dart';
import '../../../core/utils/api_result.dart';
import '../../authentication/bloc/auth_bloc.dart';
import '../../authentication/bloc/auth_state.dart';
import '../bloc/team_management_bloc.dart';
import '../repositories/team_repository.dart';
import '../../user_management/repositories/user_management_repository.dart';
import 'create_edit_team_dialog.dart';

class TeamDetailsDialog extends StatefulWidget {
  final Team team;
  final VoidCallback onTeamUpdated;
  final VoidCallback onTeamDeleted;

  const TeamDetailsDialog({
    Key? key,
    required this.team,
    required this.onTeamUpdated,
    required this.onTeamDeleted,
  }) : super(key: key);

  @override
  State<TeamDetailsDialog> createState() => _TeamDetailsDialogState();
}

class _TeamDetailsDialogState extends State<TeamDetailsDialog> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<User> _allUsers = [];
  bool _isLoadingUsers = false;
  bool _isDeletingMember = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadUsers();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() => _isLoadingUsers = true);
    try {
      final repository = context.read<UserManagementRepository>();
      final result = await repository.getAllUsers();
      
      if (result is ApiSuccess<List<User>>) {
        if (mounted) {
          setState(() {
            _allUsers = result.data;
            _isLoadingUsers = false;
          });
        }
      } else if (result is ApiFailure<List<User>>) {
        if (mounted) {
          setState(() => _isLoadingUsers = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erreur: ${result.message}')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingUsers = false);
      }
    }
  }

  Future<void> _addMember(User user) async {
    try {
      final repository = context.read<TeamRepository>();
      await repository.addTeamMember(
        teamId: widget.team.id,
        userId: user.id,
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${user.fullName} ajouté à l\'équipe'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        widget.onTeamUpdated();
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _removeMember(User user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text('Voulez-vous vraiment retirer ${user.fullName} de cette équipe ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Retirer'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isDeletingMember = true);
    try {
      final repository = context.read<TeamRepository>();
      await repository.removeTeamMember(
        teamId: widget.team.id,
        userId: user.id,
      );
      
      if (mounted) {
        setState(() => _isDeletingMember = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${user.fullName} retiré de l\'équipe'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        widget.onTeamUpdated();
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isDeletingMember = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  void _showEditDialog() {
    showDialog(
      context: context,
      builder: (context) => CreateEditTeamDialog(
        team: widget.team,
        onTeamCreated: () {
          widget.onTeamUpdated();
          Navigator.of(context).pop();
        },
      ),
    );
  }

  Future<void> _deleteTeam() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text(
          'Voulez-vous vraiment supprimer l\'équipe "${widget.team.name}" ?\n\n'
          'Cette action est irréversible et tous les membres seront retirés de l\'équipe.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      context.read<TeamManagementBloc>().add(DeleteTeam(teamId: widget.team.id));
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Équipe supprimée avec succès'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        widget.onTeamDeleted();
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  User? get manager => widget.team.manager;

  @override
  Widget build(BuildContext context) {
    final managerName = manager != null 
        ? '${manager!.firstName} ${manager!.lastName}'
        : 'Manager non défini';

    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        final currentUser = authState.user;
        final isTeamManager = currentUser != null && 
            widget.team.manager != null && 
            currentUser.id == widget.team.manager!.id;
        final isSuperuser = currentUser?.isSuperuser ?? false;
        final canManageTeam = isTeamManager || isSuperuser;

        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            width: MediaQuery.of(context).size.width * 0.7,
            height: MediaQuery.of(context).size.height * 0.8,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.team.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (canManageTeam)
                            PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert, color: Colors.white),
                              onSelected: (value) {
                                if (value == 'edit') {
                                  _showEditDialog();
                                } else if (value == 'delete') {
                                  _deleteTeam();
                                }
                              },
                              itemBuilder: (context) => [
                                const PopupMenuItem(
                                  value: 'edit',
                                  child: Row(
                                    children: [
                                      Icon(Icons.edit, size: 20),
                                      SizedBox(width: 8),
                                      Text('Modifier'),
                                    ],
                                  ),
                                ),
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(Icons.delete, size: 20, color: AppTheme.errorColor),
                                      SizedBox(width: 8),
                                      Text('Supprimer', style: TextStyle(color: AppTheme.errorColor)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.white),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.supervisor_account, color: Colors.white70, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'Manager: $managerName',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.group, color: Colors.white70, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            '${widget.team.members.length} membre(s)',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                
                if (canManageTeam)
                  TabBar(
                    controller: _tabController,
                    labelColor: AppTheme.primaryColor,
                    unselectedLabelColor: Colors.grey,
                    indicatorColor: AppTheme.primaryColor,
                    tabs: const [
                      Tab(text: 'Membres', icon: Icon(Icons.people)),
                      Tab(text: 'Ajouter', icon: Icon(Icons.person_add)),
                    ],
                  ),
                
                Expanded(
                  child: canManageTeam
                      ? TabBarView(
                          controller: _tabController,
                          children: [
                            _buildMembersTab(),
                            _buildAddMemberTab(),
                          ],
                        )
                      : _buildMembersTab(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMembersTab() {
    if (widget.team.members.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_off, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Aucun membre',
              style: TextStyle(fontSize: 18, color: Colors.grey[600]),
            ),
            const SizedBox(height: 8),
            Text(
              'Ajoutez des membres à cette équipe',
              style: TextStyle(color: Colors.grey[500]),
            ),
          ],
        ),
      );
    }

    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        final currentUser = authState.user;
        final isTeamManager = currentUser != null && 
            widget.team.manager != null && 
            currentUser.id == widget.team.manager!.id;
        final isSuperuser = currentUser?.isSuperuser ?? false;
        final canManageTeam = isTeamManager || isSuperuser;

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: widget.team.members.length,
          itemBuilder: (context, index) {
            final membership = widget.team.members[index];
            final user = membership.user;
            final isManager = manager != null && user.id == manager!.id;

            return _UserListTile(
              user: user,
              isManager: isManager,
              actionIcon: Icons.remove_circle,
              actionColor: AppTheme.errorColor,
              onAction: (isManager || !canManageTeam || _isDeletingMember)
                  ? null
                  : () => _removeMember(user),
            );
          },
        );
      },
    );
  }

  Widget _buildAddMemberTab() {
    if (_isLoadingUsers) {
      return const Center(child: CircularProgressIndicator());
    }

    return BlocBuilder<TeamManagementBloc, TeamManagementState>(
      builder: (context, teamState) {
        final allTeams = teamState is TeamsLoaded ? teamState.teams : <Team>[];
        final managerIds = allTeams
            .where((team) => team.manager != null)
            .map((team) => team.manager!.id)
            .toSet();

        final currentMemberIds = widget.team.members.map((m) => m.user.id).toSet();
        
        final availableUsers = _allUsers.where((u) {
          if (currentMemberIds.contains(u.id)) return false;
          
          if (u.role == UserRole.manager && managerIds.contains(u.id)) {
            return widget.team.manager?.id == u.id;
          }
          
          return true;
        }).toList();

        if (availableUsers.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle, size: 64, color: Colors.green[400]),
                const SizedBox(height: 16),
                Text(
                  'Aucun utilisateur disponible',
                  style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                ),
                const SizedBox(height: 8),
                Text(
                  'Les managers référents d\'équipe ne peuvent pas être ajoutés',
                  style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        return BlocBuilder<AuthBloc, AuthState>(
          builder: (context, authState) {
            final currentUser = authState.user;
            final isTeamManager = currentUser != null && 
                widget.team.manager != null && 
                currentUser.id == widget.team.manager!.id;
            final isSuperuser = currentUser?.isSuperuser ?? false;
            final canManageTeam = isTeamManager || isSuperuser;

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: availableUsers.length,
              itemBuilder: (context, index) {
                final user = availableUsers[index];

                return _UserListTile(
                  user: user,
                  isManager: false,
                  actionIcon: Icons.add_circle,
                  onAction: canManageTeam ? () => _addMember(user) : null,
                );
              },
            );
          },
        );
      },
    );
  }
}

class _UserListTile extends StatelessWidget {
  final User user;
  final bool isManager;
  final VoidCallback? onAction;
  final IconData? actionIcon;
  final Color? actionColor;

  const _UserListTile({
    required this.user,
    this.isManager = false,
    this.onAction,
    this.actionIcon,
    this.actionColor,
  });

  @override
  Widget build(BuildContext context) {
    final roleColor = _getRoleColor(user.role);
    
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: roleColor.withOpacity(0.2),
          child: Icon(_getRoleIcon(user.role), color: roleColor),
        ),
        title: Text(
          user.fullName,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user.email),
            const SizedBox(height: 4),
            Row(
              children: [
                _buildBadge(
                  label: _getRoleLabel(user.role),
                  color: roleColor,
                ),
                if (isManager) ...[
                  const SizedBox(width: 8),
                  _buildBadge(
                    label: 'Référent',
                    color: Colors.amber,
                    icon: Icons.star,
                  ),
                ],
              ],
            ),
          ],
        ),
        trailing: onAction != null && actionIcon != null
            ? IconButton(
                icon: Icon(actionIcon, color: actionColor ?? AppTheme.primaryColor),
                onPressed: onAction,
              )
            : null,
      ),
    );
  }

  Widget _buildBadge({required String label, required Color color, IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Color _getRoleColor(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return AppTheme.errorColor;
      case UserRole.manager:
        return AppTheme.secondaryColor;
      case UserRole.employee:
        return AppTheme.primaryColor;
    }
  }

  IconData _getRoleIcon(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return Icons.admin_panel_settings;
      case UserRole.manager:
        return Icons.supervisor_account;
      case UserRole.employee:
        return Icons.person;
    }
  }

  String _getRoleLabel(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return 'Admin';
      case UserRole.manager:
        return 'Manager';
      case UserRole.employee:
        return 'Employé';
    }
  }
}