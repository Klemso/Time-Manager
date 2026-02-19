import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../features/authentication/widgets/custom_text_field.dart';
import '../../../features/authentication/widgets/custom_button.dart';
import '../../../features/authentication/bloc/auth_bloc.dart';
import '../../../features/authentication/bloc/auth_state.dart';
import '../bloc/user_management_bloc.dart';
import '../bloc/user_management_event.dart';
import '../bloc/user_management_state.dart';

class CreateUserTab extends StatefulWidget {
  const CreateUserTab({super.key});

  @override
  State<CreateUserTab> createState() => _CreateUserTabState();
}

class _CreateUserTabState extends State<CreateUserTab> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  
  String _selectedRole = 'EMPLOYEE';

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _onCreatePressed() {
    if (!_formKey.currentState!.validate()) return;

    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Les mots de passe ne correspondent pas'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    context.read<UserManagementBloc>().add(
          CreateNewUser(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            firstName: _firstNameController.text.trim(),
            lastName: _lastNameController.text.trim(),
            phone: _phoneController.text.trim(),
            role: _selectedRole,
          ),
        );
  }

  void _clearForm() {
    _emailController.clear();
    _passwordController.clear();
    _confirmPasswordController.clear();
    _firstNameController.clear();
    _lastNameController.clear();
    _phoneController.clear();
    setState(() {
      _selectedRole = 'EMPLOYEE';
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<UserManagementBloc, UserManagementState>(
      listener: (context, state) {
        if (state.status == UserManagementStatus.createSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✅ ${state.successMessage ?? "Utilisateur créé"}'),
              backgroundColor: Colors.green,
            ),
          );
          _clearForm();
        } else if (state.status == UserManagementStatus.error) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('❌ ${state.errorMessage ?? "Erreur inconnue"}'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      },
      builder: (context, state) {
        final isLoading = state.status == UserManagementStatus.loading;
        final authState = context.read<AuthBloc>().state;
        final isAdmin = authState.user?.role == UserRole.admin || authState.user?.isSuperuser == true;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Info message
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange[200]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.security, color: Colors.orange[700]),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Seuls les managers et administrateurs peuvent créer des utilisateurs. Le nom d\'utilisateur sera auto-généré à partir de l\'email.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.orange[900],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Email
                CustomTextField(
                  controller: _emailController,
                  label: 'Email',
                  hint: 'exemple@entreprise.com',
                  prefixIcon: Icons.email,
                  keyboardType: TextInputType.emailAddress,
                  enabled: !isLoading,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'L\'email est requis';
                    }
                    if (!value.contains('@')) {
                      return 'Email invalide';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                
                // Username preview
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Text(
                    'Nom d\'utilisateur généré : ${_emailController.text.isNotEmpty ? _emailController.text.split('@')[0] : '...'}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // First Name
                CustomTextField(
                  controller: _firstNameController,
                  label: 'Prénom',
                  hint: 'Jean',
                  prefixIcon: Icons.person,
                  enabled: !isLoading,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Le prénom est requis';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Last Name
                CustomTextField(
                  controller: _lastNameController,
                  label: 'Nom',
                  hint: 'Dupont',
                  prefixIcon: Icons.person_outline,
                  enabled: !isLoading,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Le nom est requis';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Phone
                CustomTextField(
                  controller: _phoneController,
                  label: 'Téléphone',
                  hint: '+33 6 12 34 56 78',
                  prefixIcon: Icons.phone,
                  keyboardType: TextInputType.phone,
                  enabled: !isLoading,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Le téléphone est requis';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Role Selection
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.badge, color: Colors.grey[600]),
                          const SizedBox(width: 8),
                          Text(
                            'Rôle',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[800],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      RadioListTile<String>(
                        title: const Text('Employé'),
                        subtitle: const Text('Accès standard'),
                        value: 'EMPLOYEE',
                        groupValue: _selectedRole,
                        onChanged: isLoading ? null : (value) {
                          setState(() {
                            _selectedRole = value!;
                          });
                        },
                      ),
                      RadioListTile<String>(
                        title: const Text('Manager'),
                        subtitle: const Text('Accès étendu + gestion d\'équipe'),
                        value: 'MANAGER',
                        groupValue: _selectedRole,
                        onChanged: isLoading ? null : (value) {
                          setState(() {
                            _selectedRole = value!;
                          });
                        },
                      ),
                      if (isAdmin)
                        RadioListTile<String>(
                          title: const Text('Administrateur'),
                          subtitle: const Text('Accès complet + gestion globale'),
                          value: 'ADMIN',
                          groupValue: _selectedRole,
                          onChanged: isLoading ? null : (value) {
                            setState(() {
                              _selectedRole = value!;
                            });
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Password
                CustomTextField(
                  controller: _passwordController,
                  label: 'Mot de passe',
                  hint: 'Minimum 8 caractères',
                  prefixIcon: Icons.lock,
                  obscureText: true,
                  enabled: !isLoading,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Le mot de passe est requis';
                    }
                    if (value.length < 8) {
                      return 'Minimum 8 caractères';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Confirm Password
                CustomTextField(
                  controller: _confirmPasswordController,
                  label: 'Confirmer le mot de passe',
                  hint: 'Retapez le mot de passe',
                  prefixIcon: Icons.lock_outline,
                  obscureText: true,
                  enabled: !isLoading,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Veuillez confirmer le mot de passe';
                    }
                    if (value != _passwordController.text) {
                      return 'Les mots de passe ne correspondent pas';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 32),

                // Create Button
                CustomButton(
                  onPressed: isLoading ? null : _onCreatePressed,
                  label: 'Créer l\'utilisateur',
                  icon: Icons.person_add,
                  isLoading: isLoading,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
