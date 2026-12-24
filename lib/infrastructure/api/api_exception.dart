import 'package:dio/dio.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  factory ApiException.fromDio(DioException error) {
    final statusCode = error.response?.statusCode;
    final data = error.response?.data;
    final detail = data is Map<String, dynamic> ? data['detail'] : null;
    if (detail is String && detail.trim().isNotEmpty) {
      return ApiException(detail, statusCode: statusCode);
    }
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout) {
      return const ApiException('Le serveur HotelGest est indisponible.');
    }
    return ApiException(
      'La communication avec le serveur a échoué.',
      statusCode: statusCode,
    );
  }

  @override
  String toString() => message;
}
