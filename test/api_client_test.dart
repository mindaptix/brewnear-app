import 'package:brewnear/services/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('registers and signs in with credential routes', () async {
    final requests = <http.Request>[];
    final client = ApiClient(
      client: MockClient((request) async {
        requests.add(request);
        return http.Response('{"token":"token","user":{"id":"user-1"}}', 200);
      }),
    );

    await client.register(
      email: 'alex@example.com',
      password: 'secret123',
      name: 'Alex',
      role: 'Designer',
      co: 'Studio',
      bio: 'Coffee nearby',
      buildingIndex: 0,
    );
    await client.login('alex@example.com', 'secret123');

    expect(requests.map((r) => r.url.path), [
      '/api/auth/register',
      '/api/auth/login',
    ]);
    expect(requests.first.body, contains('Coffee nearby'));
    expect(client.token, 'token');
  });

  test(
    'uses the deployed origin for API requests and uploaded media',
    () async {
      Uri? requestedUri;
      final client = ApiClient(
        client: MockClient((request) async {
          requestedUri = request.url;
          return http.Response('{}', 200);
        }),
      );

      await client.getMe();

      expect(
        requestedUri.toString(),
        'https://brewnear.androidwithkartik.com/api/me',
      );
      expect(
        ApiClient.resolveMediaUrl('/uploads/photo.jpg'),
        'https://brewnear.androidwithkartik.com/uploads/photo.jpg',
      );
      expect(
        ApiClient.resolveMediaUrl('https://example.com/photo.jpg'),
        'https://example.com/photo.jpg',
      );
    },
  );

  test('retries a read once but never repeats a change', () async {
    final calls = <String>[];
    final client = ApiClient(
      client: MockClient((request) async {
        calls.add(request.method);
        throw http.ClientException('offline');
      }),
    );

    await expectLater(client.getMe(), throwsA(isA<ApiException>()));
    expect(calls, ['GET', 'GET']);
    calls.clear();
    await expectLater(
      client.login('a@example.com', 'secret123'),
      throwsA(isA<ApiException>()),
    );
    expect(calls, ['POST']);
  });
}
