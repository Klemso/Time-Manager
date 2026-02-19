import '../../../core/api/api_service.dart';
import '../../../core/api/api_endpoints.dart';
import '../../../core/models/models.dart';
import '../../../core/utils/api_result.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/repositories/base_repository.dart';

class UserManagementRepository extends BaseRepository {
  UserManagementRepository({
    required ApiService apiService,
    required StorageService storageService,
  }) : super(
          apiService: apiService,
          storageService: storageService,
        );

  Future<List<User>> getUsers() async {
    final token = await getTokenOrThrow();

    final result = await apiService.get<Map<String, dynamic>>(
      ApiEndpoints.users,
      authToken: token,
    );

    if (result is ApiSuccess<Map<String, dynamic>>) {
      return (result.data['users'] as List<dynamic>)
          .map((json) => User.fromJson(json as Map<String, dynamic>))
          .toList();
    } else if (result is ApiFailure<Map<String, dynamic>>) {
      throw Exception(result.message);
    } else {
      throw Exception('Unknown error occurred');
    }
  }

  Future<ApiResult<User>> createUser({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phone,
    required String role,
  }) async {
    final token = await getToken();
    if (token == null) {
      return ApiFailure(message: 'Non authentifié');
    }

    final requestData = {
      'email': email,
      'password': password,
      'first_name': firstName,
      'last_name': lastName,
      'phone': phone,
      'role': role,
    };

    final result = await apiService.post<Map<String, dynamic>>(
      ApiEndpoints.users,
      data: requestData,
      authToken: token,
    );

    if (result is ApiSuccess<Map<String, dynamic>>) {
      final userData = result.data['user'] as Map<String, dynamic>;
      final user = User.fromJson(userData);
      return ApiSuccess(user);
    } else if (result is ApiFailure<Map<String, dynamic>>) {
      return ApiFailure(
        message: result.message,
        statusCode: result.statusCode,
      );
    } else {
      return ApiFailure(message: 'Erreur inconnue');
    }
  }

  Future<ApiResult<User>> updateOwnProfile({
    required String firstName,
    required String lastName,
    required String phone,
    String? password,
  }) async {
    final token = await getToken();
    if (token == null) {
      return ApiFailure(message: 'Non authentifié');
    }

    final currentUser = await storageService.getUser();
    if (currentUser == null) {
      return ApiFailure(message: 'Utilisateur non trouvé');
    }

    final requestData = {
      'first_name': firstName,
      'last_name': lastName,
      'phone': phone,
      if (password != null && password.isNotEmpty) 'password': password,
    };

    final result = await apiService.put<Map<String, dynamic>>(
      ApiEndpoints.updateUser(currentUser.id),
      data: requestData,
      authToken: token,
    );

    if (result is ApiSuccess<Map<String, dynamic>>) {
      final userData = result.data['user'] as Map<String, dynamic>;
      final user = User.fromJson(userData);

      await storageService.saveUser(user);

      return ApiSuccess(user);
    } else if (result is ApiFailure<Map<String, dynamic>>) {
      return ApiFailure(
        message: result.message,
        statusCode: result.statusCode,
      );
    } else {
      return ApiFailure(message: 'Erreur inconnue');
    }
  }

  /// Get all users (Manager/Admin only)
  /// GET /api/users/
  Future<ApiResult<List<User>>> getAllUsers() async {
    final token = await getToken();
    if (token == null) {
      return ApiFailure(message: 'Non authentifié');
    }

    final result = await apiService.get<Map<String, dynamic>>(
      ApiEndpoints.users,
      authToken: token,
    );

    if (result is ApiSuccess<Map<String, dynamic>>) {
      // Le backend renvoie {message: "...", count: 16, users: [...]}
      final usersList = result.data['users'] as List<dynamic>;
      final users = usersList
          .map((json) => User.fromJson(json as Map<String, dynamic>))
          .toList();
      return ApiSuccess(users);
    } else if (result is ApiFailure<Map<String, dynamic>>) {
      return ApiFailure(
        message: result.message,
        statusCode: result.statusCode,
      );
    } else {
      return ApiFailure(message: 'Erreur inconnue');
    }
  }
}
