import 'package:dio/dio.dart';

enum ApiErrorType {
  noInternet,
  sessionExpired,
  forbidden,
  seatAlreadyReserved,
  bookingExpired,
  validation,
  notFound,
  rateLimited,
  server,
  unknown,
}

class ApiException implements Exception {
  final String message;
  final String errorCode;
  final int? statusCode;
  final ApiErrorType type;
  final Map<String, dynamic> errors;

  const ApiException({
    required this.message,
    required this.errorCode,
    required this.type,
    this.statusCode,
    this.errors = const {},
  });

  List<String> get unavailableSeats {
    final raw = errors['unavailable_seats'];
    if (raw is List) {
      return raw.map((e) => e.toString()).toList();
    }
    return const [];
  }

  factory ApiException.fromDioException(DioException err) {
    if (err.type == DioExceptionType.connectionError ||
        err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.sendTimeout) {
      final rawErr = '${err.message ?? ''} ${err.error ?? ''}';
      final isRefused = rawErr.contains('Connection refused') || rawErr.contains('ECONNREFUSED');
      return ApiException(
        message: isRefused
            ? 'Cannot connect to CINEFLOW server. Ensure Laravel backend is running on port 8000.'
            : 'No internet connection or server unreachable. Please check your network and try again.',
        errorCode: 'NO_INTERNET',
        type: ApiErrorType.noInternet,
      );
    }

    final status = err.response?.statusCode;
    final data = err.response?.data;
    String message = 'Something went wrong. Please try again.';
    String errorCode = 'UNKNOWN_ERROR';
    Map<String, dynamic> errors = const {};

    if (data is Map<String, dynamic>) {
      message = (data['message'] ?? message).toString();
      errorCode = (data['error_code'] ?? errorCode).toString();
      if (data['errors'] is Map<String, dynamic>) {
        errors = Map<String, dynamic>.from(data['errors'] as Map);
      }
    }

    final type = switch (status) {
      401 => ApiErrorType.sessionExpired,
      403 => ApiErrorType.forbidden,
      404 => ApiErrorType.notFound,
      409 when errorCode == 'SEAT_ALREADY_RESERVED' =>
        ApiErrorType.seatAlreadyReserved,
      410 => ApiErrorType.bookingExpired,
      422 => ApiErrorType.validation,
      429 => ApiErrorType.rateLimited,
      final s when s != null && s >= 500 => ApiErrorType.server,
      _ => ApiErrorType.unknown,
    };

    return ApiException(
      message: message,
      errorCode: errorCode,
      statusCode: status,
      type: type,
      errors: errors,
    );
  }
  @override
  String toString() => 'ApiException($errorCode, $statusCode): $message';
}
