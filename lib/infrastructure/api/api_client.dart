import 'package:dio/dio.dart';

import 'api_config.dart';
import 'api_exception.dart';

class ApiClient {
  ApiClient({ApiConfig? config})
      : _dio = Dio(
          BaseOptions(
            baseUrl: (config ?? ApiConfig.fromEnvironment()).baseUrl,
            connectTimeout: const Duration(seconds: 5),
            receiveTimeout: const Duration(seconds: 15),
            headers: const {'Accept': 'application/json'},
          ),
        );

  final Dio _dio;
  String? _accessToken;

  void setAccessToken(String? token) => _accessToken = token;

  Future<Response<T>> get<T>(String path, {Map<String, dynamic>? queryParameters}) =>
      _request(() => _dio.get<T>(path, queryParameters: queryParameters));

  Future<Response<T>> post<T>(String path, {Object? data}) =>
      _request(() => _dio.post<T>(path, data: data));

  Future<Response<T>> _request<T>(Future<Response<T>> Function() request) async {
    try {
      if (_accessToken != null) {
        _dio.options.headers['Authorization'] = 'Bearer $_accessToken';
      } else {
        _dio.options.headers.remove('Authorization');
      }
      return await request();
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}
