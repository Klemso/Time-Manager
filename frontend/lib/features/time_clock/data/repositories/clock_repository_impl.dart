import '../../../../core/api/api_service.dart';
import '../../../../core/api/api_endpoints.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/repositories/base_repository.dart';
import '../../../../core/utils/api_result.dart';
import '../../domain/entities/clock_entry.dart';
import '../../domain/repositories/i_clock_repository.dart';
import '../models/clock_entry_dto.dart';

class ClockRepositoryImpl extends BaseRepository implements IClockRepository {
  
  ClockRepositoryImpl({
    required ApiService apiService,
    required StorageService storageService,
  }) : super(apiService: apiService, storageService: storageService);

  @override
  Future<ApiResult<ClockEntry?>> getLastEntry({required String userId}) async {
    final result = await getHistory(
      userId: userId,
      page: 1,
      pageSize: 1,
    );

    if (result is ApiSuccess<List<ClockEntry>>) {
      return ApiSuccess(result.data.isNotEmpty ? result.data.first : null);
    } else if (result is ApiFailure) {
      return ApiFailure(message: (result as ApiFailure).message);
    }
    return const ApiFailure(message: 'Erreur inconnue');
  }

  @override
  Future<ApiResult<List<ClockEntry>>> getHistory({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
    bool fetchAll = false,
    int page = 1,
    int pageSize = 20,
  }) async {
    final token = await getToken(); 
    if (token == null) return const ApiFailure(message: 'Non authentifié');

    final queryParams = <String, dynamic>{};

    if (startDate != null) {
      queryParams['start'] = startDate.toIso8601String().split('T')[0];
    }
    if (endDate != null) {
      queryParams['end'] = endDate.toIso8601String().split('T')[0];
    }
    queryParams['page'] = page;
    queryParams['page_size'] = fetchAll ? 1000 : pageSize;

    final result = await apiService.get<dynamic>(
      ApiEndpoints.userClocks(userId), 
      queryParameters: queryParams,
      authToken: token,
    );

    if (result is ApiSuccess) {
      final data = (result as ApiSuccess).data;
      List<dynamic> list;

      if (data is Map<String, dynamic> && data.containsKey('results')) {
        list = data['results'];
      } else if (data is List) {
        list = data;
      } else {
        return const ApiFailure(message: 'Format invalide');
      }

      final entries = list
          .map((json) => ClockEntryDto.fromJson(json))
          .toList();

      return ApiSuccess(entries);
    } else {
      return ApiFailure(message: (result as ApiFailure).message);
    }
  }

  @override
  Future<ApiResult<ClockEntry>> clockIn({String? note}) async {
    return _createSelfEntry('IN', note);
  }

  @override
  Future<ApiResult<ClockEntry>> clockOut({String? note}) async {
    return _createSelfEntry('OUT', note);
  }

  Future<ApiResult<ClockEntry>> _createSelfEntry(String type, String? note) async {
    final token = await getToken();
    if (token == null) return const ApiFailure(message: 'Non authentifié');

    // Récupérer l'utilisateur connecté
    final user = await storageService.getUser();
    if (user == null) return const ApiFailure(message: 'Utilisateur non trouvé');

    final result = await apiService.post<Map<String, dynamic>>(
      ApiEndpoints.timeClocks,
      data: {
        'user': user.id,
        'type': type,
        'timestamp': DateTime.now().toIso8601String(),
        if (note != null) 'note': note,
      },
      authToken: token,
    );

    if (result is ApiSuccess) {
      final data = (result as ApiSuccess).data;
      return ApiSuccess(ClockEntryDto.fromJson(data as Map<String, dynamic>));
    }
    return ApiFailure(message: (result as ApiFailure).message);
  }


  @override
  Future<ApiResult<ClockEntry>> createEntry({
    required String userId,
    required ClockType type,
    required DateTime timestamp,
    String? note,
  }) async {
    final token = await getToken();
    if (token == null) return const ApiFailure(message: 'Non authentifié');

    
    final result = await apiService.post<Map<String, dynamic>>(
      ApiEndpoints.timeClocks,
      data: {
        'user': userId,
        'type': type == ClockType.clockIn ? 'IN' : 'OUT',
        'timestamp': timestamp.toIso8601String(),
        if (note != null) 'note': note,
      },
      authToken: token,
    );

    if (result is ApiSuccess) {
      final data = (result as ApiSuccess).data;
      return ApiSuccess(ClockEntryDto.fromJson(data as Map<String, dynamic>));
    }
    return ApiFailure(message: (result as ApiFailure).message);
  }
  
  @override
  Future<ApiResult<ClockEntry>> updateEntry({
    required String entryId,
    DateTime? timestamp,
    String? note,
  }) async {
    final token = await getToken();
    if (token == null) return const ApiFailure(message: 'Non authentifié');

    final Map<String, dynamic> data = {};
    
    if (timestamp != null) data['timestamp'] = timestamp.toUtc().toIso8601String();
    if (note != null) data['note'] = note;

    final url = '/clocks/$entryId/'; 

    final result = await apiService.patch<Map<String, dynamic>>(
      url,
      data: data,
      authToken: token,
    );

    if (result is ApiSuccess) {
      final responseData = (result as ApiSuccess).data;
      return ApiSuccess(ClockEntryDto.fromJson(responseData as Map<String, dynamic>));
    }
    return ApiFailure(message: (result as ApiFailure).message);
  }

  @override
  Future<ApiResult<void>> deleteEntry(String entryId) async {
    final token = await getToken();
    if (token == null) return const ApiFailure(message: 'Non authentifié');

    final url = '/clocks/$entryId/';

    final result = await apiService.delete(
      url,
      authToken: token,
    );

    if (result is ApiSuccess) {
      return const ApiSuccess(null);
    }
    return ApiFailure(message: (result as ApiFailure).message);
  }
}