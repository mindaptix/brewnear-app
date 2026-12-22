import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiClient {
  static const String _envUrl = String.fromEnvironment('API_URL');

  static String get baseUrl {
    if (_envUrl.isNotEmpty) return _envUrl;
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:4000';
    }
    return 'http://localhost:4000';
  }

  static String resolveMediaUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    if (path.startsWith('/uploads/')) {
      return '$baseUrl$path';
    }
    return path;
  }

  String? token;
  final http.Client _client;

  ApiClient({http.Client? client, this.token}) : _client = client ?? http.Client();

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer $token',
      };

  static const Duration _timeout = Duration(seconds: 4);

  Future<Map<String, dynamic>> _get(String path) async {
    final res = await _client.get(Uri.parse('$baseUrl$path'), headers: _headers).timeout(_timeout);
    return _decode(res);
  }

  Future<Map<String, dynamic>> _post(String path, [Map<String, dynamic>? body]) async {
    final res = await _client
        .post(
          Uri.parse('$baseUrl$path'),
          headers: _headers,
          body: body != null ? jsonEncode(body) : null,
        )
        .timeout(_timeout);
    return _decode(res);
  }

  Future<Map<String, dynamic>> _patch(String path, Map<String, dynamic> body) async {
    final res = await _client
        .patch(
          Uri.parse('$baseUrl$path'),
          headers: _headers,
          body: jsonEncode(body),
        )
        .timeout(_timeout);
    return _decode(res);
  }

  Future<Map<String, dynamic>> _put(String path, Map<String, dynamic> body) async {
    final res = await _client
        .put(
          Uri.parse('$baseUrl$path'),
          headers: _headers,
          body: jsonEncode(body),
        )
        .timeout(_timeout);
    return _decode(res);
  }

  Map<String, dynamic> _decode(http.Response res) {
    final decoded = res.body.isNotEmpty ? jsonDecode(res.body) as Map<String, dynamic> : <String, dynamic>{};
    if (res.statusCode >= 400) {
      throw HttpException(decoded['error']?.toString() ?? 'Request failed (${res.statusCode})');
    }
    return decoded;
  }

  Future<Map<String, dynamic>> demoLogin() async {
    final data = await _post('/api/auth/demo');
    token = data['token'] as String?;
    return data;
  }

  Future<void> signOut() async {
    try {
      if (token != null && token!.isNotEmpty) {
        await _post('/api/auth/signout');
      }
    } finally {
      token = null;
    }
  }

  Future<Map<String, dynamic>> getMe() => _get('/api/me');

  Future<Map<String, dynamic>> updateMe(Map<String, dynamic> fields) => _patch('/api/me', fields);

  Future<Map<String, dynamic>> updateLocation({
    double? latitude,
    double? longitude,
    String? currentLocationName,
    int? buildingIndex,
  }) =>
      _put('/api/me/location', {
        'latitude': ?latitude,
        'longitude': ?longitude,
        'currentLocationName': ?currentLocationName,
        'buildingIndex': ?buildingIndex,
      });

  Future<String?> uploadProfilePhoto(String filePath) async {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/me/photo'));
    if (token != null) req.headers['Authorization'] = 'Bearer $token';
    req.files.add(await http.MultipartFile.fromPath('photo', filePath));
    final streamed = await req.send().timeout(const Duration(seconds: 15));
    final res = await http.Response.fromStream(streamed);
    final data = _decode(res);
    return data['photoUrl'] as String?;
  }

  Future<Map<String, dynamic>> getNearby({String role = 'All', double? lat, double? lng}) {
    final params = <String, String>{'role': role};
    if (lat != null) params['lat'] = lat.toString();
    if (lng != null) params['lng'] = lng.toString();
    final query = Uri(queryParameters: params).query;
    return _get('/api/nearby?$query');
  }

  Future<Map<String, dynamic>> getNearbyPlaces({required double lat, required double lng}) =>
      _get('/api/places/nearby?lat=$lat&lng=$lng');

  Future<Map<String, dynamic>> getUser(String personId) => _get('/api/users/$personId');

  Future<Map<String, dynamic>> searchPlaces(String query) =>
      _get('/api/places/search?q=${Uri.encodeQueryComponent(query.trim())}');

  Future<Map<String, dynamic>> getRequests() => _get('/api/requests');

  Future<Map<String, dynamic>> sendRequest({
    required String toUserId,
    required String kind,
    required String slot,
    String note = '',
  }) =>
      _post('/api/requests', {
        'toUserId': toUserId,
        'kind': kind,
        'slot': slot,
        'note': note,
      });

  Future<Map<String, dynamic>> acceptRequest(String personId) =>
      _post('/api/requests/$personId/accept');

  Future<Map<String, dynamic>> declineRequest(String personId) =>
      _post('/api/requests/$personId/decline');

  Future<Map<String, dynamic>> getUpcomingPlans() => _get('/api/plans/upcoming');

  Future<Map<String, dynamic>> reschedulePlan(String personId, String slot) =>
      _patch('/api/plans/$personId', {'slot': slot});

  Future<Map<String, dynamic>> getMessages(String personId) =>
      _get('/api/chats/$personId/messages');

  Future<Map<String, dynamic>> sendMessage(String personId, String text) =>
      _post('/api/chats/$personId/messages', {'text': text});

  Future<Map<String, dynamic>> getPosts() => _get('/api/posts');

  Future<Map<String, dynamic>> uploadMedia(String filePath) async {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/media/upload'));
    if (token != null) req.headers['Authorization'] = 'Bearer $token';
    req.files.add(await http.MultipartFile.fromPath('file', filePath));
    final streamed = await req.send().timeout(const Duration(seconds: 30));
    final res = await http.Response.fromStream(streamed);
    return _decode(res);
  }

  Future<Map<String, dynamic>> createPost({
    required String text,
    String? imgPath,
    String? commId,
    List<Map<String, dynamic>> media = const [],
  }) =>
      _post('/api/posts', {
        'text': text,
        'imgPath': imgPath,
        'commId': commId,
        'media': media,
      });

  Future<Map<String, dynamic>> toggleLike(String postId) => _post('/api/posts/$postId/like');

  Future<Map<String, dynamic>> toggleSave(String postId) => _post('/api/posts/$postId/save');

  Future<Map<String, dynamic>> getComments(String postId) => _get('/api/posts/$postId/comments');

  Future<Map<String, dynamic>> addComment(String postId, String text) =>
      _post('/api/posts/$postId/comments', {'text': text});

  Future<Map<String, dynamic>> getCommunities({String query = ''}) {
    final q = query.trim().isEmpty ? '' : '?q=${Uri.encodeQueryComponent(query.trim())}';
    return _get('/api/communities$q');
  }

  Future<Map<String, dynamic>> toggleJoinCommunity(String commId) =>
      _post('/api/communities/$commId/join');

  Future<Map<String, dynamic>> submitReport(String details) =>
      _post('/api/safety/reports', {'reason': 'Problem report', 'details': details});
}
