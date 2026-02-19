import '../../../core/models/user.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthState {
  final AuthStatus status;
  final User? user;
  final String? errorMessage;

  AuthState({
    required this.status,
    this.user,
    this.errorMessage,
  });

  // État initial
  factory AuthState.initial() {
    return AuthState(status: AuthStatus.initial);
  }

  // État de chargement
  factory AuthState.loading() {
    return AuthState(status: AuthStatus.loading);
  }

  // État authentifié
  factory AuthState.authenticated({required User user}) {
    return AuthState(
      status: AuthStatus.authenticated,
      user: user,
    );
  }

  // État non authentifié (token non trouvé, expiré, ou logout)
  factory AuthState.unauthenticated() {
    return AuthState(status: AuthStatus.unauthenticated);
  }

  // État d'erreur
  factory AuthState.error(String message) {
    return AuthState(
      status: AuthStatus.error,
      errorMessage: message,
    );
  }

  // Getters pour faciliter l'accès
  UserRole? get role => user?.role;
  String? get userName => user?.fullName;
  bool get isAuthenticated =>
      status == AuthStatus.authenticated && user != null;
  bool get isAdmin => user?.role == UserRole.admin;
  bool get isManager => user?.role == UserRole.manager;
  bool get isEmployee => user?.role == UserRole.employee;
  bool get isSuperuser => user?.isSuperuser ?? false;
  bool get canAdminister => user?.canManageUsers ?? false;
  AuthState copyWith({
    AuthStatus? status,
    User? user,
    String? errorMessage,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
