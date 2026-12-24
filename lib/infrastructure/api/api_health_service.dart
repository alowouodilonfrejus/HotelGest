import 'api_client.dart';

class ApiHealthService {
  const ApiHealthService(this._client);

  final ApiClient _client;

  Future<String> check() async {
    final response = await _client.get<Map<String, dynamic>>('/health');
    final status = response.data?['status'];
    if (status != 'ok') throw const FormatException('Réponse API invalide.');
    return 'API connectée';
  }
}
