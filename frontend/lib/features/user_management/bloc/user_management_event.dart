
abstract class UserManagementEvent {}

class CreateNewUser extends UserManagementEvent {
  final String email;
  final String password;
  final String firstName;
  final String lastName;
  final String phone;
  final String role;

  CreateNewUser({
    required this.email,
    required this.password,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.role,
  });
}

class UpdateOwnProfile extends UserManagementEvent {
  final String firstName;
  final String lastName;
  final String phone;
  final String? password;

  UpdateOwnProfile({
    required this.firstName,
    required this.lastName,
    required this.phone,
    this.password,
  });
}
