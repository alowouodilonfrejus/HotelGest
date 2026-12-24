class ApiConfig {
  const ApiConfig({this.baseUrl = 'http://127.0.0.1:8000/api/v1', this.apiMode = false});

  final String baseUrl;
  final bool apiMode;

  factory ApiConfig.fromEnvironment() => ApiConfig(
        baseUrl: const String.fromEnvironment(
          'HOTELGEST_API_URL', defaultValue: 'http://127.0.0.1:8000/api/v1'),
        apiMode: const bool.fromEnvironment('HOTELGEST_API_MODE'),
      );
}
