import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../authentication/bloc/auth_bloc.dart';
import '../../authentication/bloc/auth_state.dart';
import '../../../core/theme/app_theme.dart';
import 'edit_profile_tab.dart';
import 'create_user_tab.dart';
import 'create_team_tab.dart';
import '../../../core/models/models.dart';

class UserManagementDialog extends StatelessWidget {
  const UserManagementDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {

        if (authState.user == null) {
          return const SizedBox.shrink();
        }

        final isMobile = MediaQuery.of(context).size.width < 600;
        final titleFontSize = isMobile ? 14.0 : 18.0;
        final subtitleFontSize = isMobile ? 11.0 : 14.0;

        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            width: MediaQuery.of(context).size.width * 0.9,
            constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
            child: DefaultTabController(
              length: authState.canAdminister ? 3 : 1, // 3 onglets pour superuser/manager, 1 pour employee
              child: Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                      ),
                    ),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          backgroundColor: Colors.white,
                          child: Icon(Icons.person, color: AppTheme.primaryColor),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                authState.user!.fullName,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: titleFontSize,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                authState.isSuperuser 
                                  ? 'Admin'
                                  : authState.user!.role.displayName,
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: subtitleFontSize,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),

                  // Tabs
                  Container(
                    color: AppTheme.backgroundColor,
                    child: TabBar(
                      labelColor: AppTheme.primaryColor,
                      unselectedLabelColor: AppTheme.textSecondary,
                      indicatorColor: AppTheme.primaryColor,
                      labelStyle: TextStyle(fontSize: isMobile ? 12.0 : 14.0),
                      tabs: [
                        Tab(
                          icon: const Icon(Icons.edit),
                          text: isMobile ? 'Profil' : 'Mon Profil',
                        ),
                        if (authState.canAdminister)
                          Tab(
                            icon: const Icon(Icons.person_add),
                            text: isMobile ? 'Utilisateur' : 'Créer un utilisateur',
                          ),
                        if (authState.canAdminister)
                          Tab(
                            icon: const Icon(Icons.groups),
                            text: isMobile ? 'Équipe' : 'Créer une équipe',
                          ),
                      ],
                    ),
                  ),

                  // Tab Content
                  Expanded(
                    child: TabBarView(
                      children: [
                        EditProfileTab(user: authState.user!),
                        if (authState.canAdminister) const CreateUserTab(),
                        if (authState.canAdminister) const CreateTeamTab(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
