import '../../../core/api/api_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/models/models.dart';
import '../../../core/repositories/base_repository.dart';
import '../models/personal_kpi.dart';
import '../models/team_kpi.dart';

class KpiRepository extends BaseRepository {
  KpiRepository({
    required ApiService apiService,
    required StorageService storageService,
  }) : super(
    apiService: apiService,
    storageService: storageService,
  );

  Future<PersonalKpi> getPersonalKpi({
    String period = 'week',
    DateTime? date,
  }) async {
    final token = await getTokenOrThrow();

    final queryParams = {'period': period};
    if (date != null) {
      queryParams['date'] = date.toIso8601String().split('T')[0]; 
    }

    final result = await apiService.get<Map<String, dynamic>>(
      '/reports/personal/',
      queryParameters: queryParams,
      authToken: token,
    );

    if (result is ApiSuccess<Map<String, dynamic>>) {
      return PersonalKpi.fromJson(result.data);
    } else if (result is ApiFailure<Map<String, dynamic>>) {
      throw Exception(result.message);
    } else {
      throw Exception('Unknown error occurred');
    }
  }

  Future<TeamKpi?> getTeamKpi({
    String period = 'week',
    DateTime? date,
  }) async {
    final token = await getTokenOrThrow();

    final queryParams = {'period': period};
    if (date != null) {
      queryParams['date'] = date.toIso8601String().split('T')[0];
    }

    final result = await apiService.get<Map<String, dynamic>>(
      '/reports/team/',
      queryParameters: queryParams,
      authToken: token,
    );

    if (result is ApiSuccess<Map<String, dynamic>>) {
      
      if (result.data['team'] == null) {
        return null;
      }
      return TeamKpi.fromJson(result.data);
    } else if (result is ApiFailure<Map<String, dynamic>>) {
      throw Exception(result.message);
    } else {
      throw Exception('Unknown error occurred');
    }
  }

  Future<Map<String, dynamic>> updateClockEntry(
    String clockId,
    Map<String, dynamic> updates,
  ) async {
    final token = await getTokenOrThrow();

    final result = await apiService.patch<Map<String, dynamic>>(
      '/clocks/$clockId/',
      data: updates,
      authToken: token,
    );

    if (result is ApiSuccess<Map<String, dynamic>>) {
      return result.data;
    } else if (result is ApiFailure<Map<String, dynamic>>) {
      throw Exception(result.message);
    } else {
      throw Exception('Unknown error occurred');
    }
  }

  Future<void> deleteClockEntry(String clockId) async {
    final token = await getTokenOrThrow();

    final result = await apiService.delete<Map<String, dynamic>>(
      '/clocks/$clockId/',
      authToken: token,
    );

    if (result is ApiFailure<Map<String, dynamic>>) {
      throw Exception(result.message);
    }
  }
}
