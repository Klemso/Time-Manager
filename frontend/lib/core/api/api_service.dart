import 'package:dio/dio.dart';
import '../models/models.dart';
import 'api_endpoints.dart';
import '../utils/platform_utils.dart';

class ApiService {
  late final Dio _dio;
  Function()? onTokenExpired;
  Function(String newToken)? onTokenRefreshed;
  String? _refreshToken;
  bool _isRefreshing = false;

  ApiService({String? baseUrl}) {
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl ?? ApiEndpoints.baseUrl,
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 3),
      headers: {
        ApiHeaders.contentType: ApiHeaders.applicationJson,
        'X-Client-Platform': PlatformUtils.getPlatform(),
      },
    ));

    _dio.options.validateStatus = (status) => status != null && status < 500;
    
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        return handler.next(options);
      },
      onError: (DioException error, ErrorInterceptorHandler handler) async {
        final path = error.requestOptions.path;
        final isAuthEndpoint = path.contains('/login') || path.contains('refresh');
        
        final data = error.response?.data;
        bool isTokenInvalidCode = false;
        if (data is Map<String, dynamic>) {
          isTokenInvalidCode = data['code'] == 'token_not_valid';
        }

        final isUnauthorized = error.response?.statusCode == 401 || isTokenInvalidCode;

        if (isUnauthorized && !isAuthEndpoint) {
          if (_isRefreshing) {
            return handler.resolve(await _retryRequest(error.requestOptions));
          }

          bool canTryRefresh = PlatformUtils.isWeb || _refreshToken != null;

          if (canTryRefresh) {
            _isRefreshing = true;
            try {
              final newToken = await _refreshAccessToken();
              if (newToken != null) {
                onTokenRefreshed?.call(newToken);
                
                final newOptions = error.requestOptions;
                newOptions.headers[ApiHeaders.authorization] = ApiHeaders.bearer(newToken);
                
                _isRefreshing = false;
                final response = await _dio.fetch(newOptions);
                return handler.resolve(response);
              } else {
                _isRefreshing = false;
                onTokenExpired?.call();
              }
            } catch (e) {
              _isRefreshing = false;
              onTokenExpired?.call();
            }
          } else {
            onTokenExpired?.call();
          }
        }
        return handler.next(error);
      },
    ));
  }

  Dio get dio => _dio;

  void setRefreshToken(String? token) {
    _refreshToken = token;
  }

  Future<Response<dynamic>> _retryRequest(RequestOptions requestOptions) async {
    return _dio.fetch(requestOptions);
  }

  Future<String?> _refreshAccessToken() async {
    try {
      final data = PlatformUtils.isWeb ? {} : {'refresh': _refreshToken};

      final dioRefresh = Dio(BaseOptions(
        baseUrl: _dio.options.baseUrl,
        headers: _dio.options.headers,
      ));

      final response = await dioRefresh.post(
        ApiEndpoints.tokenRefresh,
        data: data,
      );

      if (response.statusCode == 200 && response.data['access'] != null) {
        return response.data['access'] as String;
      }
    } catch (e) {
      return null;
    }
    return null;
  }

  Future<ApiResult<T>> _performRequest<T>(
    String method,
    String endpoint, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    String? authToken,
    T Function(Map<String, dynamic>)? fromJson,
  }) async {
    try {
      final options = Options(method: method);
      if (authToken != null) {
        options.headers = {
          ApiHeaders.authorization: ApiHeaders.bearer(authToken)
        };
      }

      final response = await _dio.request(
        endpoint,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );

      if (response.statusCode != null && response.statusCode! >= 400) {
        final message = response.data is Map<String, dynamic>
            ? response.data['message'] ?? response.data['error'] ?? response.data.toString()
            : response.data.toString();
        return ApiFailure<T>(
          message: message,
          statusCode: response.statusCode,
        );
      }

      if (fromJson != null && response.data != null) {
        if (response.data is Map<String, dynamic>) {
          return ApiSuccess(fromJson(response.data as Map<String, dynamic>));
        } else {
          return ApiSuccess(response.data as T);
        }
      } else {
        return ApiSuccess(response.data as T);
      }
    } on DioException catch (e) {
      return _handleDioError<T>(e);
    } catch (e) {
      return ApiFailure<T>(message: 'Unexpected error: ${e.toString()}');
    }
  }

  Future<ApiResult<T>> get<T>(
    String endpoint, {
    Map<String, dynamic>? queryParameters,
    String? authToken,
    T Function(Map<String, dynamic>)? fromJson,
  }) async {
    return _performRequest<T>(
      'GET',
      endpoint,
      queryParameters: queryParameters,
      authToken: authToken,
      fromJson: fromJson,
    );
  }

  Future<ApiResult<T>> post<T>(
    String endpoint, {
    dynamic data,
    String? authToken,
    T Function(Map<String, dynamic>)? fromJson,
  }) async {
    return _performRequest<T>(
      'POST',
      endpoint,
      data: data,
      authToken: authToken,
      fromJson: fromJson,
    );
  }

  Future<ApiResult<T>> put<T>(
    String endpoint, {
    dynamic data,
    String? authToken,
    T Function(Map<String, dynamic>)? fromJson,
  }) async {
    return _performRequest<T>(
      'PUT',
      endpoint,
      data: data,
      authToken: authToken,
      fromJson: fromJson,
    );
  }

  Future<ApiResult<T>> patch<T>(
    String endpoint, {
    dynamic data,
    String? authToken,
    T Function(Map<String, dynamic>)? fromJson,
  }) async {
    return _performRequest<T>(
      'PATCH',
      endpoint,
      data: data,
      authToken: authToken,
      fromJson: fromJson,
    );
  }

  Future<ApiResult<T>> delete<T>(
    String endpoint, {
    dynamic data,
    String? authToken,
    T Function(Map<String, dynamic>)? fromJson,
  }) async {
    return _performRequest<T>(
      'DELETE',
      endpoint,
      data: data,
      authToken: authToken,
      fromJson: fromJson,
    );
  }

  ApiFailure<T> _handleDioError<T>(DioException error) {
    String message = 'Network error occurred';
    int? statusCode = error.response?.statusCode;

    if (error.response?.data != null) {
      try {
        final errorData = error.response!.data;
        if (errorData is Map<String, dynamic>) {
          if (errorData.containsKey('message')) {
            message = errorData['message'].toString();
          } else if (errorData.containsKey('error')) {
            message = errorData['error'].toString();
          } 
          else if (errorData.length == 1) {
            final firstKey = errorData.keys.first;
            final firstValue = errorData[firstKey];
            
            if (firstValue is List && firstValue.isNotEmpty) {
              final errorMsg = firstValue.first.toString();
              message = '$firstKey: $errorMsg';
            } else {
              message = '$firstKey: ${firstValue.toString()}';
            }
          } else {
            message = errorData.toString();
          }
        } else {
          message = errorData.toString();
        }
      } catch (e) {
        message = 'Failed to parse error response';
      }
    } else {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
          message = 'Connection timeout';
          break;
        case DioExceptionType.receiveTimeout:
          message = 'Receive timeout';
          break;
        case DioExceptionType.connectionError:
          message = 'Connection error - check your internet';
          break;
        default:
          message = error.message ?? 'Unknown network error';
      }
    }

    return ApiFailure<T>(
      message: message,
      statusCode: statusCode,
    );
  }

  void close() {
    _dio.close();
  }
}