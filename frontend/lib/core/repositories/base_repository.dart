import '../services/storage_service.dart';
import '../api/api_service.dart';

abstract class BaseRepository {
  final ApiService apiService;
  final StorageService storageService;

  BaseRepository({
    required this.apiService,
    required this.storageService,
  });

  Future<String?> getToken() async {
    return await storageService.getAccessToken();
  }

  Future<String> getTokenOrThrow() async {
    final token = await getToken();
    if (token == null) {
      throw TokenNotFoundException('Token d\'accès non disponible');
    }
    return token;
  }
}

class TokenNotFoundException implements Exception {
  final String message;

  TokenNotFoundException(this.message);

  @override
  String toString() => 'TokenNotFoundException: $message';
}
