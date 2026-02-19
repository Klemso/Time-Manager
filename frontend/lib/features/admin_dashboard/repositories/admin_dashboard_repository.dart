import '../../../core/api/api_service.dart';
import '../../../core/api/api_endpoints.dart';
import '../../../core/models/models.dart';
import '../../../core/models/team.dart';
import '../../../core/utils/api_result.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/repositories/base_repository.dart';

class AdminDashboardRepository extends BaseRepository {
  
  AdminDashboardRepository({
    required ApiService apiService,
    required StorageService storageService,
  }) : super(apiService: apiService, storageService: storageService);

  // ========== HELPER METHODS ==========

  String _safeErrorMessage(dynamic message) {
    try {
      if (message is String) return message;
      
      if (message is Map) {
        final buffer = StringBuffer();
        for (var value in message.values) {
          if (value is List) {
            buffer.writeln(value.join('\n'));
          } else {
            buffer.writeln(value.toString());
          }
        }
        return buffer.toString().trim();
      }
      
      if (message is List) {
        return message.join('\n');
      }

      return message.toString();
    } catch (e) {
      return "Une erreur inattendue est survenue";
    }
  }

  Future<ApiResult<T>> _authenticatedRequest<T, R>({
    required Future<ApiResult<R>> Function(String token) request,
    required T Function(R data) transform,
  }) async {
    final token = await getToken();
    if (token == null) return const ApiFailure(message: 'Non authentifié');

    final result = await request(token);

    return switch (result) {
      ApiSuccess<R>(:final data) => ApiSuccess(transform(data)),
      ApiFailure(:final message, :final statusCode) => 
        ApiFailure(message: _safeErrorMessage(message), statusCode: statusCode),
      _ => const ApiFailure(message: 'Erreur inconnue'),
    };
  }

  Future<ApiResult<void>> _authenticatedVoidRequest<R>({
    required Future<ApiResult<R>> Function(String token) request,
  }) async {
    final token = await getToken();
    if (token == null) return const ApiFailure(message: 'Non authentifié');

    final result = await request(token);

    return switch (result) {
      ApiSuccess() => const ApiSuccess(null),
      ApiFailure(:final message, :final statusCode) => 
        ApiFailure(message: _safeErrorMessage(message), statusCode: statusCode),
      _ => const ApiFailure(message: 'Erreur inconnue'),
    };
  }

  // ========== USER MANAGEMENT ==========

  Future<ApiResult<List<User>>> getAllUsers() async {
    return _authenticatedRequest<List<User>, Map<String, dynamic>>(
      request: (token) => apiService.get<Map<String, dynamic>>(
        ApiEndpoints.users,
        authToken: token,
      ),
      transform: (data) => (data['users'] as List<dynamic>)
          .map((json) => User.fromJson(json as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<ApiResult<User>> updateUser({
    required String userId,
    String? email,
    String? firstName,
    String? lastName,
    String? phone,
    String? role,
    bool? isActive,
    String? password,
  }) async {
    final requestData = _buildRequestData({
      'email': email,
      'first_name': firstName,
      'last_name': lastName,
      'phone': phone,
      'role': role,
      'is_active': isActive,
      if (password != null && password.isNotEmpty) 'password': password,
    });

    return _authenticatedRequest<User, Map<String, dynamic>>(
      request: (token) => apiService.put<Map<String, dynamic>>(
        ApiEndpoints.updateUser(userId),
        data: requestData,
        authToken: token,
      ),
      transform: (data) => User.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  Future<ApiResult<void>> deleteUser(String userId) async {
    return _authenticatedVoidRequest(
      request: (token) => apiService.delete<Map<String, dynamic>>(
        ApiEndpoints.deleteUser(userId),
        authToken: token,
      ),
    );
  }

  Future<ApiResult<User>> reactivateUser(String userId) async {
    return _authenticatedRequest<User, Map<String, dynamic>>(
      request: (token) => apiService.post<Map<String, dynamic>>(
        ApiEndpoints.reactivateUser(userId),
        data: {},
        authToken: token,
      ),
      transform: (data) => User.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  // ========== TEAM MANAGEMENT ==========

  Future<ApiResult<List<Team>>> getAllTeams() async {
    return _authenticatedRequest<List<Team>, List<dynamic>>(
      request: (token) => apiService.get<List<dynamic>>(
        ApiEndpoints.teams,
        authToken: token,
      ),
      transform: (data) => data
          .map((json) => Team.fromJson(json as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<ApiResult<Team>> updateTeam({
    required String teamId,
    String? name,
    String? description,
    String? managerId,
  }) async {
    final requestData = _buildRequestData({
      'name': name,
      'description': description,
      'manager': managerId,
    });

    return _authenticatedRequest<Team, Map<String, dynamic>>(
      request: (token) => apiService.put<Map<String, dynamic>>(
        ApiEndpoints.teamDetail(teamId),
        data: requestData,
        authToken: token,
      ),
      transform: Team.fromJson,
    );
  }

  Future<ApiResult<void>> deleteTeam(String teamId) async {
    return _authenticatedVoidRequest(
      request: (token) => apiService.delete<void>(
        ApiEndpoints.teamDetail(teamId),
        authToken: token,
      ),
    );
  }

  Future<ApiResult<void>> addMemberToTeam(String teamId, String userId) async {
    return _authenticatedVoidRequest(
      request: (token) => apiService.post<Map<String, dynamic>>(
        ApiEndpoints.teamMembers(teamId),
        data: {'user_id': userId},
        authToken: token,
      ),
    );
  }

  Future<ApiResult<void>> removeMemberFromTeam(String teamId, String userId) async {
    return _authenticatedVoidRequest(
      request: (token) => apiService.delete<void>(
        ApiEndpoints.teamMembers(teamId),
        data: {'user_id': userId},
        authToken: token,
      ),
    );
  }

  Future<ApiResult<List<dynamic>>> getGlobalClocks({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final token = await getToken();
    if (token == null) return const ApiFailure(message: 'Non authentifié');

    final queryParams = {
      'start': startDate.toIso8601String(),
      'end': endDate.toIso8601String(),
    };

    final result = await apiService.get<dynamic>(
      ApiEndpoints.timeClocks,
      queryParameters: queryParams,
      authToken: token,
    );

    return switch (result) {
      ApiSuccess<dynamic>(:final data) => ApiSuccess(
        data is List<dynamic> ? data : (data as Map<String, dynamic>)['results'] as List<dynamic>? ?? []
      ),
      ApiFailure(:final message, :final statusCode) => 
        ApiFailure(message: _safeErrorMessage(message), statusCode: statusCode),
      _ => const ApiFailure(message: 'Erreur inconnue'),
    };
  }

  // ========== TEAM KPI ==========

  Future<ApiResult<Map<String, dynamic>>> getTeamKpi({
    String? teamId,
    String period = 'month',
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final url = _buildKpiUrl(teamId: teamId, period: period, startDate: startDate);

    return _authenticatedRequest<Map<String, dynamic>, Map<String, dynamic>>(
      request: (token) => apiService.get<Map<String, dynamic>>(
        url,
        authToken: token,
      ),
      transform: (data) => data,
    );
  }

  // ========== PRIVATE HELPERS ==========

  Map<String, dynamic> _buildRequestData(Map<String, dynamic?> data) {
    return Map.fromEntries(
      data.entries.where((e) => e.value != null),
    );
  }

  String _buildKpiUrl({
    String? teamId,
    required String period,
    DateTime? startDate,
  }) {
    var url = teamId != null 
        ? ApiEndpoints.teamKpiById(teamId)
        : ApiEndpoints.teamKpi;
    
    final queryParams = <String, String>{
      'period': (period == 'week' || period == 'month') ? period : 'month',
      if (startDate != null) 'date': startDate.toIso8601String().split('T')[0],
    };
    
    if (queryParams.isNotEmpty) {
      final queryString = queryParams.entries
          .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
          .join('&');
      url = url.contains('?') ? '$url&$queryString' : '$url?$queryString';
    }
    
    return url;
  }
}