import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:scp_mobile/services/api_service.dart';
import 'package:scp_mobile/services/token_storage_service.dart';
import 'package:scp_mobile/state/app_state.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  test('login with rememberMe=true sends remember_me=true and persists token', () async {
    Map<String, dynamic>? capturedLoginBody;

    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/login')) {
        capturedLoginBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Login Berhasil',
            'data': {
              'token': 'remember-token-123',
              'token_type': 'Bearer',
              'remember_me': true,
              'user': {
                'id': 1,
                'full_name': 'Siswa Uji',
                'username': 'siswa01',
                'identity_number': '12345',
                'role': 'Siswa',
                'classroom': 'XII RPL 1',
              },
            },
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/me')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 1,
              'full_name': 'Siswa Uji',
              'username': 'siswa01',
              'identity_number': '12345',
              'role': 'Siswa',
              'classroom': 'XII RPL 1',
            },
          }),
          200,
        );
      }
      return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
    });

    final storage = MemoryTokenStorage();
    final api = ApiService(baseUrl: 'https://example.test/api', client: mockClient);
    final state = AppState(
      apiService: api,
      tokenStorage: storage,
      autoStartScheduleMonitoring: false,
    );

    final res = await state.login(
      identifier: 'siswa01',
      password: 'password123',
      rememberMe: true,
    );

    expect(res.success, isTrue);
    expect(capturedLoginBody?['remember_me'], isTrue);
    expect(await storage.readToken(), 'remember-token-123');
    expect(await storage.readSavedUsername(), 'siswa01');

    // Simulasi buka ulang aplikasi dengan storage yang sama -> tetap authenticated
    final restartedState = AppState(
      apiService: ApiService(baseUrl: 'https://example.test/api', client: mockClient),
      tokenStorage: storage,
      autoStartScheduleMonitoring: false,
    );
    final authStatus = await restartedState.checkInitialAuth();
    expect(authStatus, AuthStatus.authenticated);

    state.dispose();
    restartedState.dispose();
  });

  test('login with rememberMe=false sends remember_me=false and does not persist token', () async {
    Map<String, dynamic>? capturedLoginBody;

    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/login')) {
        capturedLoginBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Login Berhasil',
            'data': {
              'token': 'session-only-token-456',
              'token_type': 'Bearer',
              'remember_me': false,
              'user': {
                'id': 2,
                'full_name': 'Siswa Sesi',
                'username': 'siswa02',
                'identity_number': '67890',
                'role': 'Siswa',
                'classroom': 'XII RPL 2',
              },
            },
          }),
          200,
        );
      }
      return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
    });

    // Simulasi sebelumnya pernah tersimpan token & username lama
    final storage = MemoryTokenStorage(initialToken: 'old-token');
    await storage.saveUsername('old-user');

    final api = ApiService(baseUrl: 'https://example.test/api', client: mockClient);
    final state = AppState(
      apiService: api,
      tokenStorage: storage,
      autoStartScheduleMonitoring: false,
    );

    final res = await state.login(
      identifier: 'siswa02',
      password: 'password123',
      rememberMe: false,
    );

    expect(res.success, isTrue);
    expect(capturedLoginBody?['remember_me'], isFalse);
    expect(api.authToken, 'session-only-token-456');
    expect(await storage.readToken(), isNull);
    expect(await storage.readSavedUsername(), isNull);

    // Simulasi tutup & buka ulang aplikasi -> harus login ulang (unauthenticated)
    final restartedState = AppState(
      apiService: ApiService(baseUrl: 'https://example.test/api', client: mockClient),
      tokenStorage: storage,
      autoStartScheduleMonitoring: false,
    );
    final authStatus = await restartedState.checkInitialAuth();
    expect(authStatus, AuthStatus.unauthenticated);

    state.dispose();
    restartedState.dispose();
  });
}
