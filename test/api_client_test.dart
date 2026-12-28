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

  test('keeps a 10 m search accurate against an older 100 m backend', () async {
    final requestedRadii = <String?>[];
    final client = ApiClient(
      client: MockClient((request) async {
        final radius = request.url.queryParameters['radiusMeters'];
        requestedRadii.add(radius);
        if (radius == '10') {
          return http.Response('{"error":"Invalid radiusMeters"}', 400);
        }
        return http.Response('''{"people":[
        {"id":"near","dist":5},
        {"id":"far","dist":75}
      ],"radiusMeters":100}''', 200);
      }),
    );

    final result = await client.getNearby(radiusMeters: 10);
    expect(requestedRadii, ['10', '100']);
    expect((result['people'] as List).length, 1);
    expect((result['people'] as List).first['id'], 'near');
    expect(result['radiusMeters'], 10);
  });

  test(
    'loads and sends chat messages through the matching API routes',
    () async {
      final requests = <http.Request>[];
      final client = ApiClient(
        client: MockClient((request) async {
          requests.add(request);
          if (request.method == 'POST') {
            return http.Response(
              '{"message":{"id":"msg-1","f":"me","x":"Hello","t":"10:30 AM"}}',
              201,
            );
          }
          return http.Response('{"messages":[]}', 200);
        }),
        token: 'chat-token',
      );

      await client.getMessages('person-1');
      final sent = await client.sendMessage('person-1', 'Hello');

      expect(
        requests.map((request) => '${request.method} ${request.url.path}'),
        [
          'GET /api/chats/person-1/messages',
          'POST /api/chats/person-1/messages',
        ],
      );
      expect(requests.last.headers['authorization'], 'Bearer chat-token');
      expect(requests.last.body, '{"text":"Hello"}');
      expect((sent['message'] as Map<String, dynamic>)['id'], 'msg-1');
    },
  );
}
