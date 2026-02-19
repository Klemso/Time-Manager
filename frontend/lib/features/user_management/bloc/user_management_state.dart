import '../../../core/models/models.dart';

enum UserManagementStatus {
  initial,
  loading,
  createSuccess,
  updateSuccess,
  error,
}

class UserManagementState {
  final UserManagementStatus status;
  final String? errorMessage;
  final String? successMessage;
  final User? user;

  const UserManagementState({
    required this.status,
    this.errorMessage,
    this.successMessage,
    this.user,
  });

  factory UserManagementState.initial() {
    return const UserManagementState(status: UserManagementStatus.initial);
  }

  factory UserManagementState.loading() {
    return const UserManagementState(status: UserManagementStatus.loading);
  }

  factory UserManagementState.createSuccess(String message) {
    return UserManagementState(
      status: UserManagementStatus.createSuccess,
      successMessage: message,
    );
  }

  factory UserManagementState.updateSuccess(String message, {User? user}) {
    return UserManagementState(
      status: UserManagementStatus.updateSuccess,
      successMessage: message,
      user: user,
    );
  }

  factory UserManagementState.error(String message) {
    return UserManagementState(
      status: UserManagementStatus.error,
      errorMessage: message,
    );
  }

  UserManagementState copyWith({
    UserManagementStatus? status,
    String? errorMessage,
    String? successMessage,
    User? user,
  }) {
    return UserManagementState(
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      successMessage: successMessage ?? this.successMessage,
      user: user ?? this.user,
    );
  }
}
