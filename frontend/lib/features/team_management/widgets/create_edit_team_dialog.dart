import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/team.dart';
import '../../../core/models/user.dart';
import '../../../core/utils/api_result.dart';
import '../bloc/team_management_bloc.dart';
import '../repositories/team_repository.dart';
import '../../user_management/repositories/user_management_repository.dart';

class CreateEditTeamDialog extends StatefulWidget {
  final Team? team; 
  final VoidCallback onTeamCreated;

  const CreateEditTeamDialog({
    Key? key,
    this.team,
    required this.onTeamCreated,
  }) : super(key: key);

  @override
  State<CreateEditTeamDialog> createState() => _CreateEditTeamDialogState();
}

class _CreateEditTeamDialogState extends State<CreateEditTeamDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  
  List<User> _allUsers = [];
  List<Team> _allTeams = [];
  bool _isLoadingUsers = false;
  bool _isLoadingTeams = false;
  bool _isSubmitting = false;
  
  String? _selectedManagerId;

  bool get _isEditing => widget.team != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.team?.name ?? '');
    _descriptionController = TextEditingController(text: widget.team?.description ?? '');
    _selectedManagerId = widget.team?.managerId ?? widget.team?.manager?.id;
    
    _loadUsers();
    _loadTeams();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() => _isLoadingUsers = true);
    try {
      final repository = context.read<UserManagementRepository>();
      final result = await repository.getAllUsers();
      
      if (mounted) {
        if (result is ApiSuccess<List<User>>) {
          setState(() {
            _allUsers = result.data;
            _isLoadingUsers = false;
          });
        } else {
          setState(() => _isLoadingUsers = false);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingUsers = false);
      }
    }
  }

  Future<void> _loadTeams() async {
    setState(() => _isLoadingTeams = true);
    try {
      final repository = context.read<TeamRepository>();
      final teams = await repository.getTeams();
      if (mounted) {
        setState(() {
          _allTeams = teams;
          _isLoadingTeams = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingTeams = false);
      }
    }
  }

  List<User> get _availableManagers {
    final currentTeamId = widget.team?.id;
    
    final managerIdsAlreadyReferent = _allTeams
        .where((team) {
          if (!_isEditing) return true;
          return team.id != currentTeamId;
        })
        .map((team) => team.managerId ?? team.manager?.id)
        .where((id) => id != null)
        .toSet();
    
    return _allUsers
        .where((u) {
          if (!u.canManageUsers) return false;
          
          if (managerIdsAlreadyReferent.contains(u.id)) {
            if (!_isEditing) return false;
            return u.id == widget.team?.managerId || u.id == widget.team?.manager?.id;
          }
          
          return true;
        })
        .toList();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedManagerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez sélectionner un manager référent'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final name = _nameController.text.trim();
    final description = _descriptionController.text.trim();
    final managerId = _selectedManagerId;

    try {
      final repository = context.read<TeamRepository>();
      
      
      if (_isEditing) {
        await repository.updateTeam(
          teamId: widget.team!.id,
          name: name,
          description: description,
          managerId: managerId,
        );
      } else {
        await repository.createTeam(
          name: name,
          description: description,
          managerId: managerId,
        );
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing ? 'Équipe modifiée avec succès' : 'Équipe créée avec succès'
            ),
            backgroundColor: AppTheme.successColor,
          ),
        );
        widget.onTeamCreated();
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = _isLoadingUsers || _isLoadingTeams;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        constraints: const BoxConstraints(maxHeight: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
              child: Row(
                children: [
                  Icon(
                    _isEditing ? Icons.edit : Icons.add_circle,
                    color: Colors.white,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _isEditing ? 'Modifier l\'équipe' : 'Créer une équipe',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextFormField(
                              controller: _nameController,
                              decoration: InputDecoration(
                                labelText: 'Nom de l\'équipe *',
                                hintText: 'Ex: Équipe Marketing',
                                prefixIcon: const Icon(Icons.groups),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                filled: true,
                                fillColor: Colors.grey[50],
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Le nom est requis';
                                }
                                if (value.trim().length < 3) {
                                  return 'Le nom doit contenir au moins 3 caractères';
                                }
                                return null;
                              },
                            ),
                            
                            const SizedBox(height: 16),
                            
                            TextFormField(
                              controller: _descriptionController,
                              decoration: InputDecoration(
                                labelText: 'Description *',
                                hintText: 'Décrivez l\'équipe et ses responsabilités',
                                prefixIcon: const Icon(Icons.description),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                filled: true,
                                fillColor: Colors.grey[50],
                              ),
                              maxLines: 3,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'La description est requise';
                                }
                                return null;
                              },
                            ),
                            
                            const SizedBox(height: 16),
                            
                            const Text(
                              'Manager référent *',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            
                            if (_availableManagers.isEmpty && !isLoading)
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.orange[50],
                                  border: Border.all(color: Colors.orange[200]!),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.warning_amber, color: Colors.orange[700]),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        'Tous les managers sont déjà référents d\'une équipe',
                                        style: TextStyle(color: Colors.orange[900]),
                                      ),
                                    ),
                                  ],
                                ),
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
                                  return _availableManagers.map((manager) {
                                    return Text('${manager.firstName} ${manager.lastName}');
                                  }).toList();
                                },
                                items: _availableManagers.map((manager) {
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
                            
                            const SizedBox(height: 16),
                            
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.blue[50],
                                borderRadius: BorderRadius.circular(12),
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
                                            fontWeight: FontWeight.bold,
                                            color: Colors.blue[700],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  _buildInfoItem('Le manager sera automatiquement ajouté comme membre'),
                                  _buildInfoItem('Un manager ne peut être référent que d\'une seule équipe'),
                                  if (!_isEditing)
                                    _buildInfoItem('Vous pourrez ajouter d\'autres membres après la création'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
            
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
                    child: const Text('Annuler'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: _isSubmitting ? null : _submit,
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Icon(_isEditing ? Icons.save : Icons.add),
                    label: Text(_isEditing ? 'Enregistrer' : 'Créer'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('• ', style: TextStyle(fontSize: 12, color: Colors.blue[700])),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 12, color: Colors.blue[700]),
            ),
          ),
        ],
      ),
    );
  }
}