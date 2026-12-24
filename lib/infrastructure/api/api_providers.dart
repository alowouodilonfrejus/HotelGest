import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';
import 'api_health_service.dart';
import 'api_auth_service.dart';
import 'secure_session_store.dart';

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final apiHealthServiceProvider = Provider<ApiHealthService>(
  (ref) => ApiHealthService(ref.watch(apiClientProvider)),
);

final secureSessionStoreProvider = Provider<SecureSessionStore>(
  (ref) => const SecureSessionStore(),
);

final apiAuthServiceProvider = Provider<ApiAuthService>(
  (ref) => ApiAuthService(
    ref.watch(apiClientProvider),
    ref.watch(secureSessionStoreProvider),
  ),
);
