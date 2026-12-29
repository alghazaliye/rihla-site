enum ApiErrorType {
  networkUnavailable,
  timeout,
  rateLimited,
  sessionExpired,
  forbidden,
  notFound,
  validation,
  seatConflict,
  conflict,
  serverError,
  unknown,
}

class ApiError implements Exception {
  const ApiError({
    required this.type,
    required this.message,
    this.code = '',
    this.httpStatus,
    this.fieldErrors = const {},
    this.details = const {},
  });

  final ApiErrorType type;
  final String message;
  final String code;
  final int? httpStatus;
  final Map<String, String> fieldErrors;
  final Map<String, dynamic> details;

  bool get isSessionExpired => type == ApiErrorType.sessionExpired;
  bool get isSeatConflict => type == ApiErrorType.seatConflict;

  @override
  String toString() => 'ApiError($type, $httpStatus, $code): $message';
}

class ApiResult<T> {
  const ApiResult._({this.data, this.error});

  factory ApiResult.success(T data) => ApiResult._(data: data);
  factory ApiResult.failure(ApiError error) => ApiResult._(error: error);

  final T? data;
  final ApiError? error;

  bool get isSuccess => error == null;
  bool get isFailure => error != null;

  R fold<R>({
    required R Function(T data) onSuccess,
    required R Function(ApiError error) onFailure,
  }) {
    if (error != null) return onFailure(error!);
    return onSuccess(data as T);
  }
}

class HostingSecurityChallengeException implements Exception {
  const HostingSecurityChallengeException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
}
