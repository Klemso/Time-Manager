import '../../../core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/models/user.dart';
import '../../authentication/bloc/auth_bloc.dart';
import '../../authentication/bloc/auth_event.dart';
import '../../../features/authentication/widgets/custom_text_field.dart';
import '../../../features/authentication/widgets/custom_button.dart';
import '../bloc/user_management_bloc.dart';
import '../bloc/user_management_event.dart';
import '../bloc/user_management_state.dart';

class EditProfileTab extends StatefulWidget {
  final User user;

  const EditProfileTab({super.key, required this.user});

  @override
  State<EditProfileTab> createState() => _EditProfileTabState();
}

class _EditProfileTabState extends State<EditProfileTab> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _phoneController;
  late TextEditingController _passwordController;
  late TextEditingController _confirmPasswordController;

  @override
  void initState() {
    super.initState();
    _firstNameController = TextEditingController(text: widget.user.firstName);
    _lastNameController = TextEditingController(text: widget.user.lastName);
    _phoneController = TextEditingController(text: widget.user.phone);
    _passwordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
    
    _passwordController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _onSavePressed() {
    if (!_formKey.currentState!.validate()) return;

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

    context.read<UserManagementBloc>().add(
          UpdateOwnProfile(
            firstName: _firstNameController.text.trim(),
            lastName: _lastNameController.text.trim(),
            phone: _phoneController.text.trim(),
            password: _passwordController.text.isEmpty
                ? null
                : _passwordController.text,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<UserManagementBloc, UserManagementState>(
      listener: (context, state) {
        if (state.status == UserManagementStatus.updateSuccess) {
          if (state.user != null) {
            context.read<AuthBloc>().add(UpdateUser(user: state.user!));
          }

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Profil mis à jour avec succès'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.of(context).pop();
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
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue[200]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue[700]),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Vous pouvez modifier vos informations personnelles. Votre email ne peut pas être changé.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.blue[900],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Email (readonly)
                CustomTextField(
                  controller: TextEditingController(text: widget.user.email),
                  label: 'Email',
                  prefixIcon: Icons.email,
                  enabled: false,
                  hint: widget.user.email,
                ),
                const SizedBox(height: 16),

                // Username (readonly - auto-generated)
                CustomTextField(
                  controller: TextEditingController(text: widget.user.email.split('@')[0]),
                  label: 'Nom d\'utilisateur (auto-généré)',
                  prefixIcon: Icons.account_circle,
                  enabled: false,
                  hint: widget.user.email.split('@')[0],
                ),
                const SizedBox(height: 16),

                // First Name
                CustomTextField(
                  controller: _firstNameController,
                  label: 'Prénom',
                  hint: 'Entrez votre prénom',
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
                  hint: 'Entrez votre nom',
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
                  hint: '+33 6 00 00 00 00',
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
                const SizedBox(height: 24),

                // Divider for password section
                const Divider(),
                const SizedBox(height: 8),
                Text(
                  'Changer le mot de passe (optionnel)',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 16),

                // New Password
                CustomTextField(
                  controller: _passwordController,
                  label: 'Nouveau mot de passe',
                  hint: 'Laissez vide pour ne pas changer',
                  prefixIcon: Icons.lock,
                  obscureText: true,
                  enabled: !isLoading,
                  validator: (value) {
                    if (value != null && value.isNotEmpty && value.length < 8) {
                      return 'Le mot de passe doit contenir au moins 8 caractères';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Confirm Password
                if (_passwordController.text.isNotEmpty)
                  CustomTextField(
                    controller: _confirmPasswordController,
                    label: 'Confirmer le mot de passe',
                    hint: 'Retapez le mot de passe',
                    prefixIcon: Icons.lock_outline,
                    obscureText: true,
                    enabled: !isLoading,
                    validator: (value) {
                      if (_passwordController.text.isNotEmpty &&
                          value != _passwordController.text) {
                        return 'Les mots de passe ne correspondent pas';
                      }
                      return null;
                    },
                  ),
                const SizedBox(height: 32),

                // Save Button
                CustomButton(
                  onPressed: isLoading ? null : _onSavePressed,
                  label: 'Enregistrer les modifications',
                  icon: Icons.save,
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
