import '../../../core/api/api_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/models/models.dart';
import '../../../core/models/team.dart';
import '../../../core/repositories/base_repository.dart';

class TeamRepository extends BaseRepository {
  TeamRepository({
    required ApiService apiService,
    required StorageService storageService,
  }) : super(
    apiService: apiService,
    storageService: storageService,
  );

  Future<List<Team>> getTeams() async {
    final token = await getTokenOrThrow();

    final result = await apiService.get<List<dynamic>>(
      '/teams/',
      authToken: token,
    );

    if (result is ApiSuccess<List<dynamic>>) {
      return result.data
          .map((json) => Team.fromJson(json as Map<String, dynamic>))
          .toList();
    } else if (result is ApiFailure<List<dynamic>>) {
      throw Exception(result.message);
    } else {
      throw Exception('Unknown error occurred');
    }
  }

  Future<Team> createTeam({
    required String name,
    required String description,
    String? managerId,
  }) async {
    final token = await getTokenOrThrow();

    final body = {
      'name': name,
      'description': description,
      if (managerId != null) 'manager': managerId,
    };

    final result = await apiService.post<Map<String, dynamic>>(
      '/teams/',
      data: body,
      authToken: token,
    );

    if (result is ApiSuccess<Map<String, dynamic>>) {
      return Team.fromJson(result.data);
    } else if (result is ApiFailure<Map<String, dynamic>>) {
      throw Exception(result.message);
    } else {
      throw Exception('Unknown error occurred');
    }
  }

  Future<void> addTeamMember({
    required String teamId,
    required String userId,
  }) async {
    final token = await getTokenOrThrow();

    final result = await apiService.post<Map<String, dynamic>>(
      '/teams/$teamId/members/',
      data: {'user_id': userId},
      authToken: token,
    );

    if (result is ApiFailure<Map<String, dynamic>>) {
      throw Exception(result.message);
    } else if (result is! ApiSuccess) {
      throw Exception('Une erreur inconnue est survenue lors de l\'ajout du membre.');
    }
  }
  Future<void> removeTeamMember({
    required String teamId,
    required String userId,
  }) async {
    final token = await getTokenOrThrow();

    final result = await apiService.delete<void>(
      '/teams/$teamId/members/',
      data: {'user_id': userId},
      authToken: token,
    );

    if (result is ApiFailure<void>) {
      throw Exception(result.message);
    }
  }

  Future<Team> updateTeam({
    required String teamId,
    String? name,
    String? description,
    String? managerId,
  }) async {
    final token = await getTokenOrThrow();

    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (description != null) body['description'] = description;
    if (managerId != null) body['manager'] = managerId;

    final result = await apiService.put<Map<String, dynamic>>(
      '/teams/$teamId/',
      data: body,
      authToken: token,
    );

    if (result is ApiSuccess<Map<String, dynamic>>) {
      return Team.fromJson(result.data);
    } else if (result is ApiFailure<Map<String, dynamic>>) {
      throw Exception(result.message);
    } else {
      throw Exception('Unknown error occurred');
    }
  }

  Future<void> deleteTeam(String teamId) async {
    final token = await getTokenOrThrow();

    final result = await apiService.delete<void>(
      '/teams/$teamId/',
      authToken: token,
    );

    if (result is ApiFailure<void>) {
      throw Exception(result.message);
    }
  }
}
