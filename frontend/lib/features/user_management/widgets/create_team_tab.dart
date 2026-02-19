import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/team.dart';
import '../../../core/models/user.dart';
import '../../../core/models/models.dart';
import '../../team_management/bloc/team_management_bloc.dart';
import '../../team_management/repositories/team_repository.dart';
import '../repositories/user_management_repository.dart';

class CreateTeamTab extends StatefulWidget {
  const CreateTeamTab({super.key});

  @override
  State<CreateTeamTab> createState() => _CreateTeamTabState();
}

class _CreateTeamTabState extends State<CreateTeamTab> {
  final _formKey = GlobalKey<FormState>();
  final _teamNameController = TextEditingController();
  final _descriptionController = TextEditingController();
  
  String? _selectedManagerId;
  final List<String> _selectedMemberIds = [];
  
  List<User> _allUsers = [];
  List<Team> _allTeams = [];
  bool _isLoadingUsers = false;
  bool _isLoadingTeams = false;
  Team? _createdTeam;

  @override
  void initState() {
    super.initState();
    _loadUsers();
    _loadTeams();
  }

  @override
  void dispose() {
    _teamNameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() => _isLoadingUsers = true);
    
    try {
      final repository = context.read<UserManagementRepository>();
      final result = await repository.getAllUsers();
      
      if (result is ApiSuccess<List<User>>) {
        setState(() {
          _allUsers = result.data;
          _isLoadingUsers = false;
        });
      } else {
        setState(() => _isLoadingUsers = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Erreur lors du chargement des utilisateurs'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      }
    } catch (e) {
      setState(() => _isLoadingUsers = false);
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

  Future<void> _loadTeams() async {
    setState(() => _isLoadingTeams = true);
    
    try {
      final repository = context.read<TeamRepository>();
      final teams = await repository.getTeams();
      
      setState(() {
        _allTeams = teams;
        _isLoadingTeams = false;
      });
    } catch (e) {
      setState(() => _isLoadingTeams = false);
    }
  }

  void _createTeam() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedManagerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez sélectionner un manager'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    context.read<TeamManagementBloc>().add(
          CreateTeam(
            name: _teamNameController.text,
            description: _descriptionController.text,
            managerId: _selectedManagerId,
          ),
        );
  }

  void _resetForm() {
    _teamNameController.clear();
    _descriptionController.clear();
    setState(() {
      _selectedManagerId = null;
      _selectedMemberIds.clear();
      _createdTeam = null;
    });
  }

  List<User> get _managers {
    final managerIdsAlreadyReferent = _allTeams
        .map((team) => team.managerId ?? team.manager?.id)
        .where((id) => id != null)
        .toSet();
    
    return _allUsers
        .where((u) => 
            u.role == UserRole.manager && // MODIFIÉ : Uniquement le rôle MANAGER strict
            u.isActive &&
            !u.isSuperuser && // SÉCURITÉ : Pas de superuser
            !managerIdsAlreadyReferent.contains(u.id))
        .toList();
  }
  
  List<User> get _employees => _allUsers.where((u) {
    // MODIFIÉ : On exclut les Admins et Superusers de la liste des membres
    if (u.role == UserRole.admin || u.isSuperuser) {
      return false;
    }
    return u.isActive;
  }).toList();

  String? _getUserCurrentTeam(String userId) {
    for (final team in _allTeams) {
      if (team.members.any((member) => member.user.id == userId)) {
        return team.name;
      }
    }
    return null;
  }

  Color _getRoleColor(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return Colors.red;
      case UserRole.manager:
        return Colors.blue;
      case UserRole.employee:
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _getRoleLabel(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return 'ADMIN';
      case UserRole.manager:
        return 'MANAGER';
      case UserRole.employee:
        return 'EMPLOYÉ';
      default:
        return 'USER';
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<TeamManagementBloc, TeamManagementState>(
      listener: (context, state) {
        if (state is TeamCreatedSuccess) {
          setState(() => _createdTeam = state.team);
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Équipe "${state.team.name}" créée avec succès !'),
              backgroundColor: AppTheme.successColor,
            ),
          );

          if (_selectedMemberIds.isNotEmpty) {
            for (final memberId in _selectedMemberIds) {
              context.read<TeamManagementBloc>().add(
                    AddTeamMember(
                      teamId: state.team.id,
                      userId: memberId,
                    ),
                  );
            }
          }
        } else if (state is TeamMemberAddedSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Membre ajouté avec succès !'),
              backgroundColor: AppTheme.successColor,
            ),
          );
        } else if (state is TeamManagementError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      },
      child: _createdTeam != null ? _buildSuccessView() : _buildFormView(),
    );
  }

  Widget _buildFormView() {
    return BlocBuilder<TeamManagementBloc, TeamManagementState>(
      builder: (context, state) {
        final isLoading = state is TeamManagementLoading || _isLoadingUsers;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.groups,
                        color: AppTheme.primaryColor,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Text(
                        'Créer une nouvelle équipe',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),

                TextFormField(
                  controller: _teamNameController,
                  decoration: InputDecoration(
                    labelText: 'Nom de l\'équipe *',
                    hintText: 'Ex: Équipe Dev Frontend',
                    prefixIcon: const Icon(Icons.badge),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Le nom de l\'équipe est requis';
                    }
                    if (value.length < 3) {
                      return 'Le nom doit contenir au moins 3 caractères';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Description *',
                    hintText: 'Décrivez le rôle et les responsabilités de l\'équipe',
                    prefixIcon: const Icon(Icons.description),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'La description est requise';
                    }
                    if (value.length < 10) {
                      return 'La description doit contenir au moins 10 caractères';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.person_pin, color: AppTheme.primaryColor),
                          const SizedBox(width: 8),
                          const Text(
                            'Manager référent *',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_isLoadingUsers || _isLoadingTeams)
                        const Center(child: CircularProgressIndicator())
                      else if (_managers.isEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Aucun manager disponible',
                              style: TextStyle(color: Colors.grey, fontSize: 14),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.orange[50],
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: Colors.orange[200]!),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.info_outline, size: 16, color: Colors.orange[700]),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Tous les managers sont déjà référents d\'une équipe',
                                      style: TextStyle(fontSize: 11, color: Colors.orange[700]),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      else
                         DropdownButtonFormField<String>(
                                value: _selectedManagerId,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  hintText: 'Sélectionner un manager',
                                  prefixIcon: const Icon(Icons.supervisor_account),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  filled: true,
                                  fillColor: Colors.grey[50],
                                  contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10).copyWith(left: 45),
                                ),
                                selectedItemBuilder: (BuildContext context) {
                                  return _managers.map((manager) {
                                    return Text('${manager.firstName} ${manager.lastName}');
                                  }).toList();
                                },
                                items: _managers.map((manager) {
                                  return DropdownMenuItem<String>(
                                    value: manager.id,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            '${manager.firstName} ${manager.lastName}',
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                                          ),
                                          Text(
                                            manager.email,
                                            style: TextStyle(
                                              color: Colors.grey[600],
                                              fontSize: 11,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  setState(() => _selectedManagerId = value);
                                },
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Veuillez sélectionner un manager';
                                  }
                                  return null;
                                },
                              ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.people, color: AppTheme.primaryColor),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Membres de l\'équipe (optionnel)',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Vous pourrez ajouter des membres plus tard',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_isLoadingUsers || _isLoadingTeams)
                        const Center(child: CircularProgressIndicator())
                      else if (_employees.isEmpty)
                        const Text(
                          'Aucun employé disponible',
                          style: TextStyle(color: Colors.grey),
                        )
                      else
                        ..._employees.map((employee) {
                          final isSelected = _selectedMemberIds.contains(employee.id);
                          final currentTeam = _getUserCurrentTeam(employee.id);
                          
                          return CheckboxListTile(
                            title: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.max,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        employee.fullName,
                                        overflow: TextOverflow.ellipsis,
                                        maxLines: 1,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: _getRoleColor(employee.role),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        _getRoleLabel(employee.role),
                                        style: const TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (currentTeam != null) ...[
                                  const SizedBox(height: 2),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.orange[100],
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      currentTeam,
                                      style: TextStyle(
                                        fontSize: 9,
                                        color: Colors.orange[900],
                                        fontWeight: FontWeight.w600,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            subtitle: Text(
                              employee.email,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                              style: const TextStyle(fontSize: 11),
                            ),
                            value: isSelected,
                            onChanged: isLoading
                                ? null
                                : (selected) {
                                    setState(() {
                                      if (selected == true) {
                                        _selectedMemberIds.add(employee.id);
                                      } else {
                                        _selectedMemberIds.remove(employee.id);
                                      }
                                    });
                                  },
                            contentPadding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                            dense: true,
                          );
                        }),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue[200]!),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.info_outline, size: 20, color: Colors.blue[700]),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Informations importantes',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.blue[700],
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '• Le manager sera automatiquement ajouté comme membre',
                        style: TextStyle(fontSize: 12, color: Colors.blue[700]),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '• Les employés avec une équipe actuelle seront transférés automatiquement',
                        style: TextStyle(fontSize: 12, color: Colors.blue[700]),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '• Un manager ne peut être référent que d\'une seule équipe',
                        style: TextStyle(fontSize: 12, color: Colors.blue[700]),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                ElevatedButton(
                  onPressed: isLoading ? null : _createTeam,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_circle_outline),
                            SizedBox(width: 8),
                            Text(
                              'Créer l\'équipe',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSuccessView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: AppTheme.successColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle,
                color: AppTheme.successColor,
                size: 80,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Équipe "${_createdTeam?.name}" créée !',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              '${_selectedMemberIds.length} membre(s) ajouté(s)',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _resetForm,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Créer une autre équipe',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
