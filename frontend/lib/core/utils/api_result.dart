sealed class ApiResult<T> {
  const ApiResult();
}

class ApiSuccess<T> extends ApiResult<T> {
  final T data;

  const ApiSuccess(this.data);

  @override
  String toString() => 'ApiSuccess(data: $data)';
}

class ApiFailure<T> extends ApiResult<T> {
  final String message;
  final int? statusCode;
  final String? errorCode;

  const ApiFailure({
    required this.message,
    this.statusCode,
    this.errorCode,
  });

  @override
  String toString() => 'ApiFailure(message: $message, statusCode: $statusCode)';
}

class ApiError {
  final String error;
  final int? code;

  const ApiError({
    required this.error,
    this.code,
  });

  factory ApiError.fromJson(Map<String, dynamic> json) {
    return ApiError(
      error: json['error'] as String? ?? 'Unknown error',
      code: json['code'] as int?,
    );
  }

  @override
  String toString() => 'ApiError(error: $error, code: $code)';
}

class ApiListResponse<T> {
  final List<T> data;
  final int? count;
  final String? next;
  final String? previous;

  const ApiListResponse({
    required this.data,
    this.count,
    this.next,
    this.previous,
  });

  factory ApiListResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJsonT,
  ) {
    final List<dynamic> dataList = json['data'] as List<dynamic>? ??
        json['results'] as List<dynamic>? ??
        (json is List ? json as List<dynamic> : []);

    return ApiListResponse<T>(
      data: dataList
          .map((item) => fromJsonT(item as Map<String, dynamic>))
          .toList(),
      count: json['count'] as int?,
      next: json['next'] as String?,
      previous: json['previous'] as String?,
    );
  }
}
