import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/models/user.dart';
import '../../../../core/models/team.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../admin_dashboard/bloc/admin_dashboard_bloc.dart';
import '../../../admin_dashboard/bloc/admin_dashboard_event.dart';

class EditUserDialog extends StatefulWidget {
  final User user;
  final List<Team> teams;
  final Function(String)? onTeamChanged;

  const EditUserDialog({
    Key? key,
    required this.user,
    required this.teams,
    this.onTeamChanged,
  }) : super(key: key);

  @override
  State<EditUserDialog> createState() => _EditUserDialogState();
}

class _EditUserDialogState extends State<EditUserDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _lastNameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _passwordController;
  late TextEditingController _confirmPasswordController; // Ajout du contrôleur
  late UserRole _selectedRole;
  String? _selectedTeamId;
  String? _initialTeamId;
  bool _showConfirmPassword = false; // Variable d'état pour l'affichage

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.firstName);
    _lastNameController = TextEditingController(text: widget.user.lastName);
    _emailController = TextEditingController(text: widget.user.email);
    _phoneController = TextEditingController(text: widget.user.phone);
    _passwordController = TextEditingController();
    _confirmPasswordController = TextEditingController(); // Initialisation
    _selectedRole = widget.user.role;

    final initialTeam = _findUserTeam();
    _initialTeamId = initialTeam?.id;
    _selectedTeamId = _initialTeamId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose(); // Dispose
    super.dispose();
  }

  /// Normalise le numéro de téléphone au format 06XXXXXXXX
  /// Gère : +336, 00336, 336, les espaces, les points, les tirets.
  String _normalizePhone(String input) {
    if (input.isEmpty) return "";
    
    // 1. Enlever tout ce qui n'est pas un chiffre
    String clean = input.replaceAll(RegExp(r'[^\d]'), '');

    // 2. Gérer le préfixe international 33 (France)
    if (clean.startsWith('33') && clean.length > 9) {
      clean = '0${clean.substring(2)}';
    } else if (clean.startsWith('0033')) {
      clean = '0${clean.substring(4)}';
    }

    // 3. Si l'utilisateur a tapé +33 (le + a été retiré à l'étape 1, mais s'il reste 33...)
    // Cette étape est couverte par le point 2, mais on s'assure que le format final est 10 chiffres commençant par 0
    if (clean.length == 9 && !clean.startsWith('0')) {
        clean = '0$clean';
    }
    
    return clean;
  }

  void _handleSave() {
    try {
      if (_formKey.currentState!.validate()) {
        // Vérification du mot de passe
        if (_passwordController.text.isNotEmpty) {
          if (_passwordController.text != _confirmPasswordController.text) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Les mots de passe ne correspondent pas'),
                backgroundColor: AppTheme.errorColor,
              ),
            );
            return;
          }
        }

        // --- LOGIQUE TÉLÉPHONE ---
        String newPhoneNormalized = _normalizePhone(_phoneController.text);
        String currentPhoneNormalized = _normalizePhone(widget.user.phone);
        
        // Si le numéro normalisé est le même, on envoie null (ou l'original) 
        // pour éviter que le backend ne détecte un "faux doublon".
        // Sinon, on envoie le numéro propre.
        String? phoneToSend;
        if (newPhoneNormalized == currentPhoneNormalized) {
          phoneToSend = widget.user.phone; // Pas de changement réel
        } else {
          phoneToSend = newPhoneNormalized; // Changement avec format propre
        }
        // -------------------------

        context.read<AdminDashboardBloc>().add(
              UpdateUser(
                userId: widget.user.id,
                firstName: _nameController.text,
                lastName: _lastNameController.text,
                email: _emailController.text,
                phone: phoneToSend, // Utilisation du téléphone traité
                role: _selectedRole != widget.user.role ? _selectedRole : null, // ✅ CHANGEMENT ICI
                isActive: widget.user.isActive,
                password: _passwordController.text.isNotEmpty
                    ? _passwordController.text
                    : null,
              ),
            );

        // Gestion des équipes (inchangée)
        if (_initialTeamId != _selectedTeamId) {
          if (_initialTeamId != null) {
            context.read<AdminDashboardBloc>().add(
                  RemoveMemberFromTeam(
                    teamId: _initialTeamId!,
                    userId: widget.user.id,
                  ),
                );
          }
          if (_selectedTeamId != null) {
            context.read<AdminDashboardBloc>().add(
                  AddMemberToTeam(
                    teamId: _selectedTeamId!,
                    userId: widget.user.id,
                  ),
                );
          }
        }

        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Une erreur est survenue lors de la modification'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Team? _findUserTeam() {
    for (var team in widget.teams) {
      if (team.members.any((m) => m.user.id == widget.user.id)) {
        return team;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Modifier l\'utilisateur'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Prénom',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.isEmpty
                      ? 'Ce champ est requis'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _lastNameController,
                  decoration: const InputDecoration(
                    labelText: 'Nom',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.isEmpty
                      ? 'Ce champ est requis'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Ce champ est requis';
                    }
                    if (!value.contains('@')) {
                      return 'Email invalide';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneController,
                  decoration: const InputDecoration(
                    labelText: 'Téléphone',
                    border: OutlineInputBorder(),
                    hintText: 'ex: 0612345678',
                  ),
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    if (value != null && value.isNotEmpty) {
                      // On normalise juste pour vérifier la longueur
                      String clean = value.replaceAll(RegExp(r'[^\d]'), '');
                      if (clean.length < 10) {
                        return 'Numéro trop court';
                      }
                      // Regex simple pour accepter les formats courants lors de la saisie
                      // Accepte: +33, 06, espaces, points, tirets
                      final phoneRegex = RegExp(r'^(\+33|0)[1-9]([-. ]?[0-9]{2}){4}$');
                      // Note : si la regex est trop stricte, on peut s'en passer car on normalise après
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  onChanged: (value) {
                    setState(() {
                      _showConfirmPassword = value.isNotEmpty;
                      if (value.isEmpty) {
                        _confirmPasswordController.clear();
                      }
                    });
                  },
                  decoration: const InputDecoration(
                    labelText: 'Nouveau mot de passe (optionnel)',
                    hintText: 'Laisser vide pour ne pas changer',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (_showConfirmPassword) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _confirmPasswordController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'Confirmer le mot de passe',
                      border: OutlineInputBorder(
                        borderSide: BorderSide(
                          color: _passwordController.text !=
                                      _confirmPasswordController.text &&
                                  _confirmPasswordController.text.isNotEmpty
                              ? AppTheme.errorColor
                              : Colors.grey,
                        ),
                      ),
                      errorText: _passwordController.text !=
                                  _confirmPasswordController.text &&
                              _confirmPasswordController.text.isNotEmpty
                          ? 'Les mots de passe ne correspondent pas'
                          : null,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                DropdownButtonFormField<UserRole>(
                  value: _selectedRole,
                  decoration: const InputDecoration(
                    labelText: 'Rôle',
                    border: OutlineInputBorder(),
                  ),
                  items: UserRole.values.map((role) {
                    return DropdownMenuItem(
                      value: role,
                      child: Text(role.displayName),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedRole = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _selectedTeamId,
                  decoration: const InputDecoration(
                    labelText: 'Équipe',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Aucune équipe'),
                    ),
                    ...widget.teams.map((team) {
                      return DropdownMenuItem(
                        value: team.id,
                        child: Text(team.name),
                      );
                    }),
                  ],
                  onChanged: (value) {
                    setState(() => _selectedTeamId = value);
                    widget.onTeamChanged?.call(value ?? '');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: _handleSave,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryColor,
            foregroundColor: Colors.white,
          ),
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}