import 'package:flutter_bloc/flutter_bloc.dart';
import 'user_management_event.dart';
import 'user_management_state.dart';
import '../repositories/user_management_repository.dart';
import '../../../core/models/models.dart';

class UserManagementBloc
    extends Bloc<UserManagementEvent, UserManagementState> {
  final UserManagementRepository _repository;

  UserManagementBloc({required UserManagementRepository repository})
      : _repository = repository,
        super(UserManagementState.initial()) {
    on<CreateNewUser>(_onCreateNewUser);
    on<UpdateOwnProfile>(_onUpdateOwnProfile);
  }

  Future<void> _onCreateNewUser(
    CreateNewUser event,
    Emitter<UserManagementState> emit,
  ) async {
    emit(UserManagementState.loading());

    try {
      final result = await _repository.createUser(
        email: event.email,
        password: event.password,
        firstName: event.firstName,
        lastName: event.lastName,
        phone: event.phone,
        role: event.role,
      );

      if (result is ApiSuccess<User>) {
        emit(UserManagementState.createSuccess(
          'Utilisateur ${result.data.fullName} créé avec succès',
        ));
      } else if (result is ApiFailure<User>) {
        emit(UserManagementState.error(result.message));
      }
    } catch (e) {
      emit(UserManagementState.error('Une erreur est survenue: $e'));
    }
  }

  Future<void> _onUpdateOwnProfile(
    UpdateOwnProfile event,
    Emitter<UserManagementState> emit,
  ) async {
    emit(UserManagementState.loading());

    try {
      final result = await _repository.updateOwnProfile(
        firstName: event.firstName,
        lastName: event.lastName,
        phone: event.phone,
        password: event.password,
      );

      if (result is ApiSuccess<User>) {
        emit(UserManagementState.updateSuccess(
          'Profil mis à jour avec succès',
          user: result.data,
        ));
      } else if (result is ApiFailure<User>) {
        emit(UserManagementState.error(result.message));
      }
    } catch (e) {
      emit(UserManagementState.error('Une erreur est survenue: $e'));
    }
  }
}
