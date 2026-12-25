import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'api_client.dart';

/// Registers this phone for push notifications and reports taps on them.
class PushService {
  String? _token;
  StreamSubscription<String>? _refreshSub;
  StreamSubscription<RemoteMessage>? _openSub;

  bool get _available => Firebase.apps.isNotEmpty;

  Future<void> start(
    ApiClient api, {
    required void Function(String type, String personId) onOpen,
  }) async {
    if (!_available) return;
    try {
      final messaging = FirebaseMessaging.instance;
      if (_openSub == null) {
        void open(RemoteMessage message) => onOpen(
          message.data['type']?.toString() ?? '',
          message.data['personId']?.toString() ?? '',
        );
        _openSub = FirebaseMessaging.onMessageOpenedApp.listen(open);
        final initial = await messaging.getInitialMessage();
        if (initial != null) open(initial);
      }
      // The backend sends to FCM tokens, so the token API stays for now.
      // ignore: deprecated_member_use
      _refreshSub ??= messaging.onTokenRefresh.listen((token) {
        _token = token;
        unawaited(_register(api, token));
      });
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token == null) return;
      _token = token;
      await _register(api, token);
    } catch (error) {
      debugPrint('Push setup failed: $error');
    }
  }

  Future<void> _register(ApiClient api, String token) async {
    if (api.token == null) return;
    try {
      await api.registerPushToken(token, Platform.isIOS ? 'ios' : 'android');
    } catch (error) {
      debugPrint('Push registration failed: $error');
    }
  }

  /// Token to remove from the server when signing out.
  String? get token => _token;

  void dispose() {
    _refreshSub?.cancel();
    _openSub?.cancel();
  }
}
