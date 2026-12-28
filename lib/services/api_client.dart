import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final int statusCode;
  final String message;
  const ApiException(this.statusCode, this.message);
  @override
  String toString() => message;
}

class ApiClient {
  static const String _envUrl = String.fromEnvironment('API_URL');
  static const String _defaultUrl = 'https://brewnear.androidwithkartik.com';

  static String get baseUrl {
    final configured = _envUrl.trim();
    if (configured.isEmpty) return _defaultUrl;
    return configured.replaceFirst(RegExp(r'(/api)?/+$|/api$'), '');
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

  ApiClient({http.Client? client, this.token})
    : _client = client ?? http.Client();

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer $token',
  };

  static const Duration _timeout = Duration(seconds: 15);

  /// Runs a request and turns every connection problem into an [ApiException]
  /// with status 0 and a message that can be shown as it is.
  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() request, {
    Duration timeout = _timeout,
  }) async {
    try {
      return _decode(await request().timeout(timeout));
    } on TimeoutException {
      throw const ApiException(0, 'The connection is too slow. Try again.');
    } on SocketException {
      throw const ApiException(0, 'No internet connection. Try again.');
    } on HandshakeException {
      throw const ApiException(0, 'Could not connect securely. Try again.');
    } on http.ClientException {
      throw const ApiException(0, 'No internet connection. Try again.');
    }
  }

  Future<Map<String, dynamic>> _get(String path) async {
    Future<Map<String, dynamic>> attempt() =>
        _send(() => _client.get(Uri.parse('$baseUrl$path'), headers: _headers));
    try {
      return await attempt();
    } on ApiException catch (error) {
      // Reading twice is harmless, so ride out a short network drop.
      if (error.statusCode != 0 && error.statusCode < 500) rethrow;
      await Future<void>.delayed(const Duration(milliseconds: 800));
      return attempt();
    }
  }

  Future<Map<String, dynamic>> _post(
    String path, [
    Map<String, dynamic>? body,
  ]) => _send(
    () => _client.post(
      Uri.parse('$baseUrl$path'),
      headers: _headers,
      body: body != null ? jsonEncode(body) : null,
    ),
  );

  Future<Map<String, dynamic>> _patch(String path, Map<String, dynamic> body) =>
      _send(
        () => _client.patch(
          Uri.parse('$baseUrl$path'),
          headers: _headers,
          body: jsonEncode(body),
        ),
      );

  Future<Map<String, dynamic>> _put(String path, Map<String, dynamic> body) =>
      _send(
        () => _client.put(
          Uri.parse('$baseUrl$path'),
          headers: _headers,
          body: jsonEncode(body),
        ),
      );

  Future<Map<String, dynamic>> _delete(
    String path, [
    Map<String, dynamic>? body,
  ]) => _send(
    () => _client.delete(
      Uri.parse('$baseUrl$path'),
      headers: _headers,
      body: body != null ? jsonEncode(body) : null,
    ),
  );

  Future<Map<String, dynamic>> _upload(
    String path,
    String field,
    String filePath,
    Duration timeout,
  ) => _send(() async {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl$path'));
    if (token != null) req.headers['Authorization'] = 'Bearer $token';
    req.files.add(await http.MultipartFile.fromPath(field, filePath));
    return http.Response.fromStream(await _client.send(req));
  }, timeout: timeout);

  Map<String, dynamic> _decode(http.Response res) {
    Object? decoded;
    try {
      decoded = res.body.isEmpty ? null : jsonDecode(res.body);
    } on FormatException {
      decoded = null;
    }
    final data = decoded is Map<String, dynamic>
        ? decoded
        : <String, dynamic>{};
    if (res.statusCode >= 400) {
      throw ApiException(
        res.statusCode,
        _errorText(data['error']) ??
            (res.statusCode >= 500
                ? 'The server is not responding. Try again soon.'
                : 'Request failed (${res.statusCode})'),
      );
    }
    return data;
  }

  static String? _errorText(Object? error) {
    if (error is String) return error;
    if (error is Map && error['fieldErrors'] is Map) {
      for (final entry in (error['fieldErrors'] as Map).entries) {
        final messages = entry.value;
        if (messages is List && messages.isNotEmpty) {
          return '${entry.key}: ${messages.first}';
        }
      }
    }
    return null;
  }

  Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String name,
    required String role,
    required String co,
    required String bio,
    required int buildingIndex,
    bool acceptedTerms = false,
  }) async {
    final data = await _post('/api/auth/register', {
      'email': email,
      'password': password,
      'name': name,
      'role': role,
      'co': co,
      'bio': bio,
      'buildingIndex': buildingIndex,
      'acceptedTerms': acceptedTerms,
    });
    token = data['token'] as String?;
    return data;
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final data = await _post('/api/auth/login', {
      'email': email,
      'password': password,
    });
    token = data['token'] as String?;
    return data;
  }

  Future<Map<String, dynamic>> getChats() => _get('/api/chats');
  Future<Map<String, dynamic>> getBuildings() => _get('/api/buildings');

  Future<Map<String, dynamic>> getConfig() => _get('/api/config');

  Future<void> forgotPassword(String email) =>
      _post('/api/auth/forgot', {'email': email});

  Future<Map<String, dynamic>> resetPassword(
    String email,
    String code,
    String password,
  ) async {
    final data = await _post('/api/auth/reset', {
      'email': email,
      'code': code,
      'password': password,
    });
    token = data['token'] as String?;
    return data;
  }

  Future<void> sendVerifyCode() => _post('/api/auth/verify/send');

  Future<void> verifyEmail(String code) =>
      _post('/api/auth/verify', {'code': code});

  Future<void> deleteAccount(String password) =>
      _delete('/api/me', {'password': password});

  Future<void> registerPushToken(String pushToken, String platform) => _post(
    '/api/notifications/token',
    {'token': pushToken, 'platform': platform},
  );

  Future<Map<String, dynamic>> getBlocks() => _get('/api/safety/blocks');

  Future<void> blockUser(String personId) =>
      _post('/api/safety/blocks/$personId');

  Future<void> unblockUser(String personId) =>
      _delete('/api/safety/blocks/$personId');

  Future<void> signOut({String? pushToken}) async {
    try {
      if (token != null && token!.isNotEmpty) {
        await _post('/api/auth/signout', {'fcmToken': ?pushToken});
      }
    } finally {
      token = null;
    }
  }

  Future<Map<String, dynamic>> acceptTerms() => _post('/api/me/accept-terms');

  Future<Map<String, dynamic>> getMe() => _get('/api/me');

  Future<Map<String, dynamic>> updateMe(Map<String, dynamic> fields) =>
      _patch('/api/me', fields);

  Future<Map<String, dynamic>> updateLocation({
    double? latitude,
    double? longitude,
    String? currentLocationName,
    int? buildingIndex,
  }) => _put('/api/me/location', {
    'latitude': ?latitude,
    'longitude': ?longitude,
    'currentLocationName': ?currentLocationName,
    'buildingIndex': ?buildingIndex,
  });

  Future<String?> uploadProfilePhoto(String filePath) async {
    final data = await _upload(
      '/api/me/photo',
      'photo',
      filePath,
      const Duration(seconds: 45),
    );
    return data['photoUrl'] as String?;
  }

  Future<Map<String, dynamic>> getNearby({
    String role = 'All',
    int radiusMeters = 500,
    double? lat,
    double? lng,
  }) async {
    final params = <String, String>{
      'role': role,
      'radiusMeters': '$radiusMeters',
    };
    if (lat != null) params['lat'] = lat.toString();
    if (lng != null) params['lng'] = lng.toString();
    final query = Uri(queryParameters: params).query;
    return _get('/api/nearby?$query');
  }

  Future<Map<String, dynamic>> getNearbyPlaces({
    required double lat,
    required double lng,
  }) => _get('/api/places/nearby?lat=$lat&lng=$lng');

  Future<Map<String, dynamic>> getUser(String personId) =>
      _get('/api/users/$personId');

  Future<Map<String, dynamic>> searchPlaces(String query) =>
      _get('/api/places/search?q=${Uri.encodeQueryComponent(query.trim())}');

  Future<Map<String, dynamic>> getRequests() => _get('/api/requests');

  Future<Map<String, dynamic>> sendRequest({
    required String toUserId,
    required String kind,
    required String slot,
    DateTime? at,
    String place = '',
    String note = '',
  }) => _post('/api/requests', {
    'toUserId': toUserId,
    'kind': kind,
    'slot': slot,
    'slotAt': ?at?.millisecondsSinceEpoch,
    'place': place,
    'note': note,
  });

  Future<void> withdrawRequest(String personId) =>
      _delete('/api/requests/$personId');

  Future<Map<String, dynamic>> acceptRequest(String personId) =>
      _post('/api/requests/$personId/accept');

  Future<Map<String, dynamic>> declineRequest(String personId) =>
      _post('/api/requests/$personId/decline');

  Future<Map<String, dynamic>> getUpcomingPlans() =>
      _get('/api/plans/upcoming');

  Future<Map<String, dynamic>> changePlan(
    String personId, {
    required String slot,
    DateTime? at,
    String? place,
  }) => _patch('/api/plans/$personId', {
    'slot': slot,
    'slotAt': ?at?.millisecondsSinceEpoch,
    'place': ?place,
  });

  Future<void> cancelPlan(String personId) => _delete('/api/plans/$personId');

  Future<void> answerMet(String personId, bool met) =>
      _post('/api/plans/$personId/met', {'met': met});

  Future<Map<String, dynamic>> getMessages(String personId) =>
      _get('/api/chats/$personId/messages');

  Future<Map<String, dynamic>> sendMessage(String personId, String text) =>
      _post('/api/chats/$personId/messages', {'text': text});

  /// One page of posts, newest first. Without a filter this is the home feed.
  Future<Map<String, dynamic>> getPosts({
    String? before,
    String? communityId,
    bool savedOnly = false,
  }) {
    final params = {
      'before': ?before,
      'communityId': ?communityId,
      if (savedOnly) 'saved': 'true',
    };
    return _get(
      params.isEmpty
          ? '/api/posts'
          : '/api/posts?${Uri(queryParameters: params).query}',
    );
  }

  Future<Map<String, dynamic>> getPost(String postId) =>
      _get('/api/posts/${Uri.encodeComponent(postId)}');

  Future<void> deletePost(String postId) =>
      _delete('/api/posts/${Uri.encodeComponent(postId)}');

  Future<Map<String, dynamic>> uploadMedia(String filePath) => _upload(
    '/api/media/upload',
    'file',
    filePath,
    const Duration(minutes: 3),
  );

  Future<Map<String, dynamic>> createPost({
    required String text,
    String? imgPath,
    String? commId,
    List<Map<String, dynamic>> media = const [],
  }) => _post('/api/posts', {
    'text': text,
    'imgPath': imgPath,
    'commId': commId,
    'media': media,
  });

  Future<Map<String, dynamic>> toggleLike(String postId) =>
      _post('/api/posts/$postId/like');

  Future<Map<String, dynamic>> toggleSave(String postId) =>
      _post('/api/posts/$postId/save');

  Future<Map<String, dynamic>> getComments(String postId) =>
      _get('/api/posts/$postId/comments');

  Future<Map<String, dynamic>> addComment(String postId, String text) =>
      _post('/api/posts/$postId/comments', {'text': text});

  Future<void> deleteComment(String postId, String commentId) =>
      _delete('/api/posts/$postId/comments/$commentId');

  Future<Map<String, dynamic>> getCommunity(String commId) =>
      _get('/api/communities/$commId');

  Future<Map<String, dynamic>> createCommunity({
    required String name,
    required String about,
    String when = '',
  }) => _post('/api/communities', {'name': name, 'about': about, 'when': when});

  Future<void> deleteCommunity(String commId) =>
      _delete('/api/communities/$commId');

  Future<Map<String, dynamic>> getCommunities({String query = ''}) {
    final q = query.trim().isEmpty
        ? ''
        : '?q=${Uri.encodeQueryComponent(query.trim())}';
    return _get('/api/communities$q');
  }

  Future<Map<String, dynamic>> toggleJoinCommunity(String commId) =>
      _post('/api/communities/$commId/join');

  Future<void> submitReport({
    required String reason,
    String details = '',
    String? targetId,
    String? postId,
    String? commentId,
    String? communityId,
  }) => _post('/api/safety/reports', {
    'reason': reason,
    'details': details,
    'targetId': ?targetId,
    'postId': ?postId,
    'commentId': ?commentId,
    'communityId': ?communityId,
  });
}
