// API Endpoints Constants
// Centralized location for all API endpoint URLs
// Matches the Django urlpatterns from backend/user/urls.py
// 
// Recent changes (Backend API refactor):
// - Removed old endpoints: /users/create/, /users/list/, /users/me/, /users/update-self/, /users/delete-self/, /users/token/
// - Consolidated to REST-style endpoints: /users/ for list/create, /users/{id}/ for get/update/delete
// - Added managers-only endpoints: /users/managers/, /users/{id}/reactivate/
// - Soft delete behavior: DELETE sets is_active=false instead of removing records
// - Role restrictions: Employees can only access their own data, Managers can access all active users

class ApiEndpoints {
  static const String baseUrl = '/api'; 

  static const String login = '/users/login/';
  static const String logout = '/users/logout/';

  static const String users = '/users/'; 
  
  static const String managers = '/users/managers/';
  static String reactivateUser(String userId) => '/users/$userId/reactivate/'; 

  static String getUserById(String userId) => '/users/$userId/'; 
  static String updateUser(String userId) => '/users/$userId/'; 
  static String deleteUser(String userId) => '/users/$userId/'; 

  static String userClocks(String userId) => '/users/$userId/clocks/';

  static const String tokenRefresh = '/users/token/refresh/';

  static const String timeClocks = '/clocks/';
  static String timeClockDetail(String clockId) => '/clocks/$clockId/';

  static const String clockIn = '/clocks/';
  static const String clockOut = '/clocks/'; 

  static const String personalKpi = '/reports/personal/';
  static const String teamKpi = '/reports/team/';

  static const String teams = '/teams/';
  static String teamDetail(String teamId) => '/teams/$teamId/';
  static String teamMembers(String teamId) => '/teams/$teamId/members/';
  static String teamKpiById(String teamId) => '/reports/team/?team_id=$teamId';

  static const String health = '/health/';
  static const String testData = '/test-data/';
}

class ApiMethods {
  static const String get = 'GET';
  static const String post = 'POST';
  static const String put = 'PUT';
  static const String delete = 'DELETE';
}

class ApiHeaders {
  static const String contentType = 'Content-Type';
  static const String authorization = 'Authorization';
  static const String applicationJson = 'application/json';

  static String bearer(String token) => 'Bearer $token';
}
