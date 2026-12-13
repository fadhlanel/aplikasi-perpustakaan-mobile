import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:pustaka_digital/core/api_client.dart';
import 'package:pustaka_digital/providers/auth_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => ApiClient.testClient = null);

  test('registrasi tahap awal memakai endpoint staged', () async {
    Uri? requestedUri;
    ApiClient.testClient = MockClient((request) async {
      requestedUri = request.url;
      return httpResponse({
        'data': {'registration_token': 'token-uji'},
      });
    });

    final provider = AuthProvider();
    final result = await provider.registerStart(
      nama: 'Siswa Uji',
      nis: '1234',
      email: 'siswa@gmail.com',
    );

    expect(result, isTrue);
    expect(requestedUri?.path, endsWith('/register/start'));
  });
}

http.Response httpResponse(Object body) => http.Response(
  jsonEncode(body),
  200,
  headers: {'content-type': 'application/json'},
);
