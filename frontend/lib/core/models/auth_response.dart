import 'user.dart';

class AuthResponse {
  final String message;
  final User user;
  final AuthTokens tokens;

  const AuthResponse({
    required this.message,
    required this.user,
    required this.tokens,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      message: json['message'] as String,
      user: User.fromJson(json['user'] as Map<String, dynamic>),
      tokens: AuthTokens.fromJson(json['tokens'] as Map<String, dynamic>),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'message': message,
      'user': user.toJson(),
      'tokens': tokens.toJson(),
    };
  }

  @override
  String toString() {
    return 'AuthResponse(message: $message, user: ${user.email}, hasTokens: ${tokens.access.isNotEmpty})';
  }
}

class AuthTokens {
  final String access;
  final String? refresh;

  const AuthTokens({
    required this.access,
    this.refresh,
  });

  factory AuthTokens.fromJson(Map<String, dynamic> json) {
    return AuthTokens(
      access: json['access'] as String,
      refresh: json['refresh'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'access': access,
      'refresh': refresh,
    };
  }

  bool get isValid => access.isNotEmpty;

  @override
  String toString() {
    return 'AuthTokens(access: ${access.substring(0, 20)}..., refresh: ${refresh != null ? '${refresh!.substring(0, 20)}...' : 'null'})';
  }
}

class LoginRequest {
  final String email;
  final String password;

  const LoginRequest({
    required this.email,
    required this.password,
  });

  Map<String, dynamic> toJson() => {
    'email': email,
    'password': password,
  };

  @override
  String toString() {
    return 'LoginRequest(email: $email, password: [HIDDEN])';
  }
}

class RegisterRequest {
  final String email;
  final String password;
  final String firstName;
  final String lastName;
  final String phone;
  final UserRole role;

  const RegisterRequest({
    required this.email,
    required this.password,
    required this.firstName,
    required this.lastName,
    required this.phone,
    this.role = UserRole.employee,
  });

  Map<String, dynamic> toJson() {
    return {
      'email': email,
      'password': password,
      'first_name': firstName,
      'last_name': lastName,
      'phone': phone,
      'role': role.value,
    };
  }

  @override
  String toString() {
    return 'RegisterRequest(email: $email, name: $firstName $lastName, role: ${role.value})';
  }
}
