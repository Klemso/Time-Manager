
import 'dart:convert';
import '../../../core/api/api_service.dart';
import '../../../core/api/api_endpoints.dart';
import '../../../core/models/models.dart';
import '../../../core/services/storage_service.dart';

class AuthRepository {
  final ApiService _apiService;
  final StorageService _storageService;

  AuthRepository({
    required ApiService apiService,
    required StorageService storageService,
  })  : _apiService = apiService,
        _storageService = storageService;

  Future<ApiResult<AuthResponse>> login({
    required String email,
    required String password,
  }) async {
    final loginRequest = LoginRequest(
      email: email,
      password: password,
    );

    final result = await _apiService.post<AuthResponse>(
      ApiEndpoints.login,
      data: loginRequest.toJson(),
      fromJson: AuthResponse.fromJson,
    );

    if (result is ApiSuccess<AuthResponse>) {
      await _storageService.saveTokens(result.data.tokens);
      await _storageService.saveUser(result.data.user);
    }

    return result;
  }

  Future<void> logout() async {
    try {
      await _apiService.post(ApiEndpoints.logout);
    } catch (e) {
    } finally {
      await _storageService.clearAll();
    }
  }

  Future<bool> isLoggedIn() async {
    return await _storageService.isLoggedIn();
  }

  Future<User?> getCurrentUser() async {
    return await _storageService.getUser();
  }

  Future<String?> getAccessToken() async {
    return await _storageService.getAccessToken();
  }

  Future<User?> tryAutoLogin() async {
  try {
    final token = await _storageService.getAccessToken();
    final storedUser = await _storageService.getUser();

    if (token == null || token.isEmpty || storedUser == null) {
      try {
        return await _tryRefreshAndGetUser();
      } catch (e) {
        return null;
      }
    }

      final result = await _apiService.get<User>(
        ApiEndpoints.getUserById(storedUser.id),
        authToken: token,
        fromJson: (json) => User.fromJson(json['user']),
      );


      if (result is ApiSuccess<User>) {
        await _storageService.saveUser(result.data);
        return result.data;
      } else {
        if (result is ApiFailure<User>) {
        }
        try {
          return await _tryRefreshAndGetUser();
        } catch (e) {
          return null;
        }
      }
    } catch (e, stackTrace) {
      try {
        return await _tryRefreshAndGetUser();
      } catch (e2) {
        return null;
      }
    }
  }

  Future<String?> refreshToken() async {
    try {
      final dio = _apiService.dio;
      final response = await dio.post(ApiEndpoints.tokenRefresh, data: {});
      
      if (response.statusCode == 200 && response.data['access'] != null) {
        final newAccessToken = response.data['access'] as String;
        
        final tokens = AuthTokens(
          access: newAccessToken,
        );
        await _storageService.saveTokens(tokens);
        return newAccessToken;
      }
    } catch (e) {
      return null;
    }
    return null;
  }

  Future<User?> _tryRefreshAndGetUser() async {
    final newToken = await refreshToken();
    
    if (newToken == null) {
      await _storageService.clearAll();
      return null;
    }


    try {
      String userId;
      final storedUser = await _storageService.getUser();

      if (storedUser != null) {
        userId = storedUser.id;
      } else {
        userId = _getUserIdFromToken(newToken);
      }

      final result = await _apiService.get<User>(
        ApiEndpoints.getUserById(userId),
        authToken: newToken,
        fromJson: (json) => User.fromJson(json['user']),
      );

      if (result is ApiSuccess<User>) {
        await _storageService.saveUser(result.data);
        return result.data;
      } else {
        if (result is ApiFailure<User>) {
        }
      }
    } catch (e) {
      await _storageService.clearAll();
    }
    
    return null;
  }

  String _getUserIdFromToken(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) {
        throw Exception('Token JWT invalide');
      }

      final payload = parts[1];
      String normalized = base64Url.normalize(payload);
      final String decoded = utf8.decode(base64Url.decode(normalized));
      final Map<String, dynamic> payloadMap = json.decode(decoded);

      if (payloadMap.containsKey('user_id')) {
        return payloadMap['user_id'].toString();
      } else {
        throw Exception('user_id manquant dans le token');
      }
    } catch (e) {
      throw Exception('Impossible de lire l\'ID utilisateur du token');
    }
  }

}
