import '../../../core/models/models.dart';

abstract class AuthEvent {}

class LoginRequested extends AuthEvent {
  final String email;
  final String password;

  LoginRequested({required this.email, required this.password});
}

class QuickLoginAsManager extends AuthEvent {}

class QuickLoginAsEmployee extends AuthEvent {}

class LogoutRequested extends AuthEvent {}

class TokenExpired extends AuthEvent {}

class CheckAuthStatus extends AuthEvent {}

class UpdateUser extends AuthEvent {
  final User user;

  UpdateUser({required this.user});
}
