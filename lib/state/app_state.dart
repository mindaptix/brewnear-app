import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../services/live_chat_service.dart';

enum AppRoute { splash, onboard, setup, signIn, main }

const Object _unset = Object();

class AppState {
  final AppRoute route;
  final int mainTab; // 0: Home, 1: Nearby, 2: Requests, 3: Profile (me)

  final UserProfile me;
  final bool onboarded;
  final bool gotIn;
  final bool refreshed;
  final bool showHomeSkeleton;
  final bool isRefreshingFeed;

  // Onboarding & setup steps
  final int obSlide;
  final int setupStep;

  // Nearby filter & live discovery
  final String roleFilter;
  final int nearbyRadiusMeters;
  final List<Person> nearbyPeople;
  final List<Community> communities;
  final bool isScanningNearby;
  final String? nearbyError;

  // Requests & Match
  final String reqTab; // 'in' or 'out'
  final String selectedKind;
  final String selectedSlot;
  final Map<String, String> sent; // personId -> kind
  final Map<String, List<String>> outNotes; // personId -> [kind, slot, note]
  final Map<String, String> inReq; // personId -> 'wait'|'ok'|'no'
  final Map<String, List<String>> inNotes;
  final Map<String, bool> accepted;
  final Map<String, List<String>> plans;
  final Map<String, String> planPlaces;

  // Match celebration context
  final String matchWith;
  final List<String> matchKind;

  // Feed, Likes, Comments, Communities
  final List<PostItem> userPosts;
  final Map<String, bool> liked;
  final Map<String, List<CommentItem>> comments;
  final Map<String, bool> joined;

  // Chat & Inbox
  final Map<String, List<ChatMessage>> chat;
  final Map<String, ChatMessage> chatPreviews;
  final Map<String, bool> unread;
  final String? activeChatPersonId;
  final bool isTyping;

  // Privacy & Settings
  final bool visibleOnRadar;
  final bool socShowOnlyAfterCoffee;

  // Current Location (prompted on every app entry)
  final String? currentLocationName;
  final double? latitude;
  final double? longitude;
  final bool locationPromptedThisSession;

  // UI Overlays
  final AppNotificationData? currentNotification;
  final String? currentToast;

  AppState({
    this.route = AppRoute.splash,
    this.mainTab = 0,
    UserProfile? me,
    this.onboarded = false,
    this.gotIn = false,
    this.refreshed = false,
    this.showHomeSkeleton = false,
    this.isRefreshingFeed = false,
    this.obSlide = 0,
    this.setupStep = 0,
    this.roleFilter = 'All',
    this.nearbyRadiusMeters = 10,
    this.nearbyPeople = const [],
    this.communities = const [],
    this.isScanningNearby = false,
    this.nearbyError,
    this.reqTab = 'in',
    this.selectedKind = 'coffee',
    this.selectedSlot = 'Today 6:00 PM',
    this.sent = const {},
    this.outNotes = const {},
    this.inReq = const {},
    this.inNotes = const {},
    this.accepted = const {},
    this.plans = const {},
    this.planPlaces = const {},
    this.matchWith = '',
    this.matchKind = const [],
    this.userPosts = const [],
    this.liked = const {},
    this.comments = const {},
    this.joined = const {},
    Map<String, List<ChatMessage>>? chat,
    this.chatPreviews = const {},
    this.unread = const {},
    this.activeChatPersonId,
    this.isTyping = false,
    this.visibleOnRadar = true,
    this.socShowOnlyAfterCoffee = true,
    this.currentLocationName,
    this.latitude,
    this.longitude,
    this.locationPromptedThisSession = false,
    this.currentNotification,
    this.currentToast,
  }) : me = me ?? UserProfile(),
       chat = chat ?? defaultChat;

  static const Map<String, List<ChatMessage>> defaultChat = {};

  int get pendingReceivedCount => inReq.values.where((v) => v == 'wait').length;
  int get unreadChatsCount => unread.length;
  List<PostItem> get allPosts => userPosts;
  String get activeLocationName =>
      (currentLocationName != null && currentLocationName!.isNotEmpty)
      ? currentLocationName!
      : buildingByIndex(me.buildingIndex).name;

  AppState copyWith({
    AppRoute? route,
    int? mainTab,
    UserProfile? me,
    bool? onboarded,
    bool? gotIn,
    bool? refreshed,
    bool? showHomeSkeleton,
    bool? isRefreshingFeed,
    int? obSlide,
    int? setupStep,
    String? roleFilter,
    int? nearbyRadiusMeters,
    List<Person>? nearbyPeople,
    List<Community>? communities,
    bool? isScanningNearby,
    Object? nearbyError = _unset,
    String? reqTab,
    String? selectedKind,
    String? selectedSlot,
    Map<String, String>? sent,
    Map<String, List<String>>? outNotes,
    Map<String, String>? inReq,
    Map<String, List<String>>? inNotes,
    Map<String, bool>? accepted,
    Map<String, List<String>>? plans,
    Map<String, String>? planPlaces,
    String? matchWith,
    List<String>? matchKind,
    List<PostItem>? userPosts,
    Map<String, bool>? liked,
    Map<String, List<CommentItem>>? comments,
    Map<String, bool>? joined,
    Map<String, List<ChatMessage>>? chat,
    Map<String, ChatMessage>? chatPreviews,
    Map<String, bool>? unread,
    Object? activeChatPersonId = _unset,
    bool? isTyping,
    bool? visibleOnRadar,
    bool? socShowOnlyAfterCoffee,
    Object? currentLocationName = _unset,
    Object? latitude = _unset,
    Object? longitude = _unset,
    bool? locationPromptedThisSession,
    Object? currentNotification = _unset,
    Object? currentToast = _unset,
  }) {
    return AppState(
      route: route ?? this.route,
      mainTab: mainTab ?? this.mainTab,
      me: me ?? this.me,
      onboarded: onboarded ?? this.onboarded,
      gotIn: gotIn ?? this.gotIn,
      refreshed: refreshed ?? this.refreshed,
      showHomeSkeleton: showHomeSkeleton ?? this.showHomeSkeleton,
      isRefreshingFeed: isRefreshingFeed ?? this.isRefreshingFeed,
      obSlide: obSlide ?? this.obSlide,
      setupStep: setupStep ?? this.setupStep,
      roleFilter: roleFilter ?? this.roleFilter,
      nearbyRadiusMeters: nearbyRadiusMeters ?? this.nearbyRadiusMeters,
      nearbyPeople: nearbyPeople ?? this.nearbyPeople,
      communities: communities ?? this.communities,
      isScanningNearby: isScanningNearby ?? this.isScanningNearby,
      nearbyError: identical(nearbyError, _unset)
          ? this.nearbyError
          : nearbyError as String?,
      reqTab: reqTab ?? this.reqTab,
      selectedKind: selectedKind ?? this.selectedKind,
      selectedSlot: selectedSlot ?? this.selectedSlot,
      sent: sent ?? this.sent,
      outNotes: outNotes ?? this.outNotes,
      inReq: inReq ?? this.inReq,
      inNotes: inNotes ?? this.inNotes,
      accepted: accepted ?? this.accepted,
      plans: plans ?? this.plans,
      planPlaces: planPlaces ?? this.planPlaces,
      matchWith: matchWith ?? this.matchWith,
      matchKind: matchKind ?? this.matchKind,
      userPosts: userPosts ?? this.userPosts,
      liked: liked ?? this.liked,
      comments: comments ?? this.comments,
      joined: joined ?? this.joined,
      chat: chat ?? this.chat,
      chatPreviews: chatPreviews ?? this.chatPreviews,
      unread: unread ?? this.unread,
      activeChatPersonId: identical(activeChatPersonId, _unset)
          ? this.activeChatPersonId
          : activeChatPersonId as String?,
      isTyping: isTyping ?? this.isTyping,
      visibleOnRadar: visibleOnRadar ?? this.visibleOnRadar,
      socShowOnlyAfterCoffee:
          socShowOnlyAfterCoffee ?? this.socShowOnlyAfterCoffee,
      currentLocationName: identical(currentLocationName, _unset)
          ? this.currentLocationName
          : currentLocationName as String?,
      latitude: identical(latitude, _unset)
          ? this.latitude
          : latitude as double?,
      longitude: identical(longitude, _unset)
          ? this.longitude
          : longitude as double?,
      locationPromptedThisSession:
          locationPromptedThisSession ?? this.locationPromptedThisSession,
      currentNotification: identical(currentNotification, _unset)
          ? this.currentNotification
          : currentNotification as AppNotificationData?,
      currentToast: identical(currentToast, _unset)
          ? this.currentToast
          : currentToast as String?,
    );
  }
}

class AppNotifier extends Notifier<AppState> {
  static const String _storageKey = 'brewnear-live-1';
  static const String _tokenKey = 'brewnear-auth-token';

  Timer? _notifTimer;
  Timer? _toastTimer;
  Timer? _chatPollTimer;
  int _nearbyScanGeneration = 0;
  final ApiClient _api = ApiClient();
  final LiveChatService _liveChat = LiveChatService();
  bool _backendOnline = false;
  bool _disposed = false;

  // Navigation callbacks for notification taps
  void Function(String personId)? onOpenMatchFromNotif;
  void Function(String personId)? onOpenChatFromNotif;
  VoidCallback? onOpenRequestsFromNotif;

  @override
  AppState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _notifTimer?.cancel();
      _toastTimer?.cancel();
      _chatPollTimer?.cancel();
      _liveChat.disconnect();
    });
    Future.microtask(init);
    return AppState();
  }

  Future<void> init() async {
    unawaited(_loadBuildings());
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_disposed) return;
      if (prefs.getString(_tokenKey)?.isNotEmpty != true) {
        await prefs.remove(_storageKey);
        return;
      }
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        state = state.copyWith(
          me: data['me'] is Map<String, dynamic>
              ? UserProfile.fromJson(data['me'] as Map<String, dynamic>)
              : null,
          onboarded: data['onboarded'] as bool?,
          gotIn: data['gotIn'] as bool?,
          refreshed: data['refreshed'] as bool?,
          visibleOnRadar: data['visible'] as bool?,
          currentLocationName: data['locationName'],
          latitude: data['latitude'],
          longitude: data['longitude'],
          socShowOnlyAfterCoffee: data['socShow'] as bool?,
          sent: data['sent'] is Map
              ? Map<String, String>.from(data['sent'] as Map)
              : null,
          outNotes: data['outNotes'] is Map
              ? (data['outNotes'] as Map).map(
                  (k, v) => MapEntry(k as String, List<String>.from(v as List)),
                )
              : null,
          inReq: data['inReq'] is Map
              ? Map<String, String>.from(data['inReq'] as Map)
              : null,
          inNotes: data['inNotes'] is Map
              ? (data['inNotes'] as Map).map(
                  (k, v) => MapEntry(k as String, List<String>.from(v as List)),
                )
              : null,
          accepted: data['accepted'] is Map
              ? Map<String, bool>.from(data['accepted'] as Map)
              : null,
          liked: data['liked'] is Map
              ? Map<String, bool>.from(data['liked'] as Map)
              : null,
          joined: data['joined'] is Map
              ? Map<String, bool>.from(data['joined'] as Map)
              : null,
          unread: data['unread'] is Map
              ? Map<String, bool>.from(data['unread'] as Map)
              : null,
          plans: data['plans'] is Map
              ? (data['plans'] as Map).map(
                  (k, v) => MapEntry(k as String, List<String>.from(v as List)),
                )
              : null,
          userPosts: data['posts'] is List
              ? (data['posts'] as List)
                    .map((e) => PostItem.fromJson(e as Map<String, dynamic>))
                    .toList()
              : null,
          comments: data['cmts'] is Map
              ? (data['cmts'] as Map).map(
                  (k, v) => MapEntry(
                    k as String,
                    (v as List)
                        .map(
                          (e) =>
                              CommentItem.fromJson(e as Map<String, dynamic>),
                        )
                        .toList(),
                  ),
                )
              : null,
          chat: data['chat'] is Map
              ? (data['chat'] as Map).map(
                  (k, v) => MapEntry(
                    k as String,
                    (v as List)
                        .map(
                          (e) =>
                              ChatMessage.fromJson(e as Map<String, dynamic>),
                        )
                        .toList(),
                  ),
                )
              : null,
          chatPreviews: data['chatPreviews'] is Map
              ? (data['chatPreviews'] as Map).map(
                  (k, v) => MapEntry(
                    k as String,
                    ChatMessage.fromJson(Map<String, dynamic>.from(v as Map)),
                  ),
                )
              : null,
        );
      }
    } catch (_) {
      // Ignore corrupted state and use defaults
    }
    unawaited(_syncFromBackend());
  }

  Future<void> _loadBuildings() async {
    try {
      final response = await _api.getBuildings();
      final buildings = (response['buildings'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(
            (item) => Building(
              item['id'] as int,
              item['name'] as String,
              item['dist'] as int? ?? 0,
              latitude: (item['latitude'] as num?)?.toDouble(),
              longitude: (item['longitude'] as num?)?.toDouble(),
            ),
          );
      setBuildings(buildings);
      if (!_disposed) state = state.copyWith();
    } catch (_) {
      // Profile setup remains available while the backend is unavailable.
    }
  }

  Future<void> _syncFromBackend() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString(_tokenKey);
      if (savedToken == null || savedToken.isEmpty) return;
      _api.token = savedToken;
      _liveChat.connect(
        token: savedToken,
        onMessage: _onLiveMessage,
        onRequestChanged: () => unawaited(_syncFromBackend()),
        onReconnect: () {
          final personId = state.activeChatPersonId;
          if (personId != null) {
            unawaited(_loadChat(personId).then((_) => _refreshChatThreads()));
          } else {
            unawaited(_refreshChatThreads());
          }
        },
      );
      if (_disposed) return;
      _backendOnline = true;
      await _loadBuildings();

      final results = await Future.wait([
        _api.getMe(),
        _api.getRequests(),
        _api.getUpcomingPlans(),
        _api.getPosts(),
        _api.getCommunities(),
        _api.getNearby(
          lat: state.latitude,
          lng: state.longitude,
          radiusMeters: state.nearbyRadiusMeters,
        ),
        _api.getChats(),
      ]);
      if (_disposed) return;

      final meData = results[0];
      final reqData = results[1];
      final plansData = results[2];
      final postsData = results[3];
      final commData = results[4];
      final nearbyData = results[5];
      final chatsData = results[6];

      for (final group in [
        reqData['incoming'],
        reqData['outgoing'],
        plansData['plans'],
      ]) {
        for (final raw in (group as List? ?? const [])) {
          final entry = raw as Map<String, dynamic>;
          final person = entry['person'];
          if (person is Map<String, dynamic>) {
            setLivePeople([Person.fromJson(person)]);
          }
        }
      }

      final nextMe = UserProfile.fromJson(meData);
      final nextInReq = <String, String>{};
      final nextInNotes = <String, List<String>>{};
      for (final r in (reqData['incoming'] as List? ?? const [])) {
        final m = r as Map<String, dynamic>;
        final pid = m['personId'] as String;
        nextInReq[pid] = m['status'] as String? ?? 'wait';
        nextInNotes[pid] = [
          m['kind'] as String? ?? 'coffee',
          m['slot'] as String? ?? 'Today 6:00 PM',
          m['note'] as String? ?? '',
        ];
      }

      final nextSent = <String, String>{};
      final nextOutNotes = <String, List<String>>{};
      for (final r in (reqData['outgoing'] as List? ?? const [])) {
        final m = r as Map<String, dynamic>;
        final pid = m['personId'] as String;
        nextSent[pid] = m['kind'] as String? ?? 'coffee';
        nextOutNotes[pid] = [
          m['kind'] as String? ?? 'coffee',
          m['slot'] as String? ?? 'Today 6:00 PM',
          m['note'] as String? ?? '',
        ];
      }

      final nextAccepted = <String, bool>{};
      final nextPlans = <String, List<String>>{};
      final nextPlanPlaces = <String, String>{};
      for (final p in (plansData['plans'] as List? ?? const [])) {
        final m = p as Map<String, dynamic>;
        final pid = m['personId'] as String;
        nextAccepted[pid] = true;
        nextPlans[pid] = [
          m['kind'] as String? ?? 'coffee',
          m['slot'] as String? ?? 'Today 6:00 PM',
        ];
        nextPlanPlaces[pid] = m['place'] as String? ?? '';
      }

      final nextLiked = <String, bool>{};
      final backendPosts = <PostItem>[];
      for (final rawPost in (postsData['posts'] as List? ?? const [])) {
        final m = rawPost as Map<String, dynamic>;
        final post = PostItem.fromJson(m);
        backendPosts.add(post);
        if (m['isLiked'] == true) {
          nextLiked[post.id] = true;
        }
      }

      final nextJoined = <String, bool>{};
      for (final rawComm in (commData['communities'] as List? ?? const [])) {
        final m = rawComm as Map<String, dynamic>;
        if (m['joined'] == true) {
          nextJoined[m['id'] as String] = true;
        }
      }

      final communities = (commData['communities'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Community.fromJson)
          .toList();
      final people = (nearbyData['people'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Person.fromJson)
          .toList();
      setLivePeople(people);
      final unread = <String, bool>{};
      final chatPreviews = <String, ChatMessage>{};
      for (final raw in (chatsData['threads'] as List? ?? const [])) {
        final thread = raw as Map<String, dynamic>;
        if (thread['unread'] == true) {
          unread[thread['personId'] as String] = true;
        }
        final lastMessage = thread['lastMessage'];
        if (lastMessage is Map<String, dynamic>) {
          chatPreviews[thread['personId'] as String] = ChatMessage.fromJson(
            lastMessage,
          );
        }
      }

      state = state.copyWith(
        me: nextMe,
        currentLocationName: meData['currentLocationName'],
        latitude: (meData['latitude'] as num?)?.toDouble(),
        longitude: (meData['longitude'] as num?)?.toDouble(),
        inReq: nextInReq,
        inNotes: nextInNotes,
        sent: nextSent,
        outNotes: nextOutNotes,
        accepted: nextAccepted,
        plans: nextPlans,
        planPlaces: nextPlanPlaces,
        userPosts: backendPosts,
        nearbyPeople: people,
        communities: communities,
        unread: unread,
        chatPreviews: chatPreviews,
        liked: nextLiked,
        joined: nextJoined,
      );
      _save();
    } catch (error) {
      if (error is ApiException && error.statusCode == 401 && !_disposed) {
        _backendOnline = false;
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_tokenKey);
        await prefs.remove(_storageKey);
        _api.token = null;
        _liveChat.disconnect();
        clearLivePeople();
        state = AppState(route: AppRoute.signIn);
      } else {
        // One failed endpoint or a short network interruption does not make a
        // saved session unusable. Let individual actions retry their APIs.
        _backendOnline = _api.token?.isNotEmpty == true;
      }
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = {
        'me': state.me.toJson(),
        'onboarded': state.onboarded,
        'gotIn': state.gotIn,
        'refreshed': state.refreshed,
        'visible': state.visibleOnRadar,
        'socShow': state.socShowOnlyAfterCoffee,
        'locationName': state.currentLocationName,
        'latitude': state.latitude,
        'longitude': state.longitude,
        'sent': state.sent,
        'outNotes': state.outNotes,
        'inReq': state.inReq,
        'inNotes': state.inNotes,
        'accepted': state.accepted,
        'liked': state.liked,
        'joined': state.joined,
        'unread': state.unread,
        'plans': state.plans,
        'posts': state.userPosts.map((e) => e.toJson()).toList(),
        'cmts': state.comments.map(
          (k, v) => MapEntry(k, v.map((c) => c.toJson()).toList()),
        ),
        'chat': state.chat.map(
          (k, v) => MapEntry(k, v.map((m) => m.toJson()).toList()),
        ),
        'chatPreviews': state.chatPreviews.map(
          (k, v) => MapEntry(k, v.toJson()),
        ),
      };
      await prefs.setString(_storageKey, jsonEncode(payload));
    } catch (_) {}
  }

  void finishSplash() {
    if (state.route != AppRoute.splash) return;
    if (state.onboarded) {
      state = state.copyWith(route: AppRoute.main, showHomeSkeleton: true);
      Future.delayed(const Duration(milliseconds: 750), () {
        if (_disposed) return;
        state = state.copyWith(showHomeSkeleton: false);
      });
    } else {
      state = state.copyWith(route: AppRoute.onboard);
    }
  }

  void setTab(int idx) {
    HapticFeedback.selectionClick();
    state = state.copyWith(mainTab: idx);
    if (idx == 1) {
      unawaited(scanNearby());
    } else if (idx == 2 && _backendOnline) {
      unawaited(_syncFromBackend());
    }
  }

  Future<void> scanNearby({String? role}) async {
    final generation = ++_nearbyScanGeneration;
    final activeRole = role ?? state.roleFilter;
    final radiusMeters = state.nearbyRadiusMeters;
    state = state.copyWith(isScanningNearby: true, nearbyError: null);

    List<Person>? fetched;
    final scanDelay = Future<void>.delayed(const Duration(milliseconds: 950));
    try {
      if (!_backendOnline) throw StateError('Not signed in');
      final res = await _api.getNearby(
        role: activeRole,
        radiusMeters: radiusMeters,
        lat: state.latitude,
        lng: state.longitude,
      );
      final rawList = res['people'] as List? ?? const [];
      fetched = rawList
          .whereType<Map<String, dynamic>>()
          .map(Person.fromJson)
          .toList();
    } catch (_) {
      if (!_disposed && generation == _nearbyScanGeneration) {
        state = state.copyWith(
          nearbyError: 'Could not load nearby people. Tap the radar to retry.',
        );
      }
    }

    await scanDelay;
    if (_disposed || generation != _nearbyScanGeneration) return;
    state = state.copyWith(
      isScanningNearby: false,
      nearbyPeople: fetched ?? state.nearbyPeople,
    );
    if (fetched != null) setLivePeople(fetched);
  }

  void setReqTab(String key) {
    state = state.copyWith(reqTab: key);
  }

  void setSetupStep(int step) {
    state = state.copyWith(setupStep: step);
  }

  void backFromSetup() {
    if (state.onboarded) {
      state = state.copyWith(route: AppRoute.main, mainTab: 3);
    } else {
      state = state.copyWith(route: AppRoute.onboard);
    }
  }

  void nextOnboarding() {
    if (state.obSlide < 2) {
      state = state.copyWith(obSlide: state.obSlide + 1);
    } else {
      state = state.copyWith(route: AppRoute.setup, setupStep: 0);
    }
  }

  void skipToSetup() {
    state = state.copyWith(route: AppRoute.setup, setupStep: 0);
  }

  void openSignIn() {
    state = state.copyWith(route: AppRoute.signIn);
  }

  void backFromSignIn() {
    state = state.copyWith(route: AppRoute.onboard);
  }

  Future<void> signIn(String email, String password) async {
    clearLivePeople();
    final data = await _api.login(email.trim(), password);
    final token = data['token'] as String?;
    if (token == null || token.isEmpty) {
      throw StateError('Login returned no token');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    _backendOnline = true;
    await _loadBuildings();
    state = AppState(
      route: AppRoute.main,
      onboarded: true,
      me: UserProfile.fromJson(data['user'] as Map<String, dynamic>),
    );
    await _syncFromBackend();
  }

  Future<void> register(String email, String password) async {
    clearLivePeople();
    final data = await _api.register(
      email: email.trim(),
      password: password,
      name: state.me.name,
      role: state.me.role,
      co: state.me.co,
      bio: state.me.bio,
      buildingIndex: state.me.buildingIndex,
    );
    final token = data['token'] as String?;
    if (token == null || token.isEmpty) {
      throw StateError('Registration returned no token');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    _backendOnline = true;
    await _loadBuildings();
    completeSetup();
    final photo = state.me.photoPath;
    if (photo.isNotEmpty &&
        !photo.startsWith('/uploads/') &&
        !photo.startsWith('http')) {
      try {
        await _api.uploadProfilePhoto(photo);
      } catch (_) {
        showToast('Profile created. Photo upload failed.');
      }
    }
    await _syncFromBackend();
  }

  void openEditProfile() {
    state = state.copyWith(setupStep: 0, route: AppRoute.setup);
  }

  void updateProfileBasics({
    required String name,
    required String role,
    required String co,
    String? bio,
  }) {
    final nextMe = state.me.copyWith(
      name: name.trim().isNotEmpty ? name.trim() : null,
      role: role.trim().isNotEmpty ? role.trim() : null,
      co: co.trim().isNotEmpty ? co.trim() : null,
      bio: bio?.trim(),
    );
    state = state.copyWith(me: nextMe);
    _save();
    if (_backendOnline) {
      unawaited(
        _api
            .updateMe({
              'name': nextMe.name,
              'role': nextMe.role,
              'co': nextMe.co,
              'bio': nextMe.bio,
            })
            .catchError((_) => <String, dynamic>{}),
      );
    }
  }

  void updateProfilePhoto(String path) {
    state = state.copyWith(me: state.me.copyWith(photoPath: path));
    _save();
    showToast('Photo updated');
    if (_backendOnline) {
      unawaited(
        _api
            .uploadProfilePhoto(path)
            .then((url) {
              if (url != null && !_disposed) {
                state = state.copyWith(me: state.me.copyWith(photoPath: url));
                _save();
              }
            })
            .catchError((_) {}),
      );
    }
  }

  void setBuilding(int idx) {
    final building = buildingByIndex(idx);
    state = state.copyWith(
      me: state.me.copyWith(buildingIndex: idx),
      currentLocationName: null,
      latitude: building.latitude,
      longitude: building.longitude,
    );
    _save();
    unawaited(scanNearby());
    if (_backendOnline) {
      unawaited(
        _api
            .updateLocation(buildingIndex: idx, currentLocationName: null)
            .catchError((_) => <String, dynamic>{}),
      );
    }
  }

  void markLocationPrompted() {
    if (!state.locationPromptedThisSession) {
      state = state.copyWith(locationPromptedThisSession: true);
    }
  }

  void setCurrentLocation({required String name, double? lat, double? lng}) {
    state = state.copyWith(
      currentLocationName: name,
      latitude: lat,
      longitude: lng,
      locationPromptedThisSession: true,
    );
    _save();
    unawaited(scanNearby());
    showToast('Location set to $name');
    if (_backendOnline) {
      unawaited(
        _api
            .updateLocation(
              latitude: lat,
              longitude: lng,
              currentLocationName: name,
            )
            .catchError((_) => <String, dynamic>{}),
      );
    }
  }

  Future<List<Map<String, dynamic>>> fetchNearbyPlaces() async {
    try {
      double? lat = state.latitude;
      double? lng = state.longitude;
      if (lat == null || lng == null) {
        final perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.whileInUse ||
            perm == LocationPermission.always) {
          final pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 6),
            ),
          );
          lat = pos.latitude;
          lng = pos.longitude;
        }
      }
      if (lat == null || lng == null) return const [];
      if (!_backendOnline) return const [];
      final res = await _api.getNearbyPlaces(lat: lat, lng: lng);
      return (res['places'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<Map<String, dynamic>>> searchRealPlaces(String query) async {
    try {
      if (query.trim().length < 2) return const [];
      if (!_backendOnline) return const [];
      final res = await _api.searchPlaces(query);
      return (res['places'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<String?> fetchAndUseCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return 'Location services are turned off. Please enable GPS.';
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return 'Location permission denied. Allow access or pick a tower below.';
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return 'Location permission is permanently denied. Enable it in Settings.';
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );

      String label =
          '${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}';
      try {
        final placemarks = await Geocoding().placemarkFromCoordinates(
          pos.latitude,
          pos.longitude,
        );
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          final parts = [
            if ((p.subLocality ?? '').isNotEmpty) p.subLocality!,
            if ((p.locality ?? '').isNotEmpty) p.locality!,
          ];
          if (parts.isNotEmpty) {
            label = parts.join(', ');
          } else if ((p.name ?? '').isNotEmpty) {
            label = p.name!;
          }
        }
      } catch (_) {
        // Keep coordinate fallback if reverse geocoding fails
      }

      if (_disposed) return null;
      setCurrentLocation(name: label, lat: pos.latitude, lng: pos.longitude);
      return null;
    } catch (e) {
      return 'Could not get current location. Try again or pick a tower below.';
    }
  }

  void updateSocials({
    required String li,
    required String ig,
    required String yt,
    required String fb,
  }) {
    state = state.copyWith(
      me: state.me.copyWith(
        linkedin: li.trim(),
        instagram: ig.trim(),
        youtube: yt.trim(),
        facebook: fb.trim(),
      ),
    );
    _save();
    if (_backendOnline) {
      unawaited(
        _api
            .updateMe({
              'linkedin': li.trim(),
              'instagram': ig.trim(),
              'youtube': yt.trim(),
              'facebook': fb.trim(),
            })
            .catchError((_) => <String, dynamic>{}),
      );
    }
  }

  void completeSetup() {
    final wasOnboarded = state.onboarded;
    state = state.copyWith(
      setupStep: 0,
      onboarded: true,
      route: AppRoute.main,
      mainTab: wasOnboarded ? 3 : 0,
    );
    if (wasOnboarded) {
      showToast('Profile updated');
    } else {
      showToast('Profile ready. You are visible nearby.');
    }
    _save();
  }

  void setRoleFilter(String role) {
    state = state.copyWith(roleFilter: role);
  }

  void setNearbyRadius(int radiusMeters) {
    state = state.copyWith(
      nearbyRadiusMeters: radiusMeters,
      nearbyPeople: [],
      nearbyError: null,
    );
    unawaited(scanNearby());
  }

  void increaseNearbyRadius() {
    const steps = [10, 50, 100, 250, 500, 750, 1000];
    final index = steps.indexOf(state.nearbyRadiusMeters);
    setNearbyRadius(steps[(index + 1) % steps.length]);
  }

  void toggleLike(String postId) {
    final nowLiked = !(state.liked[postId] ?? false);
    if (nowLiked) HapticFeedback.lightImpact();
    state = state.copyWith(liked: {...state.liked, postId: nowLiked});
    _save();
    if (_backendOnline) {
      unawaited(_api.toggleLike(postId).catchError((_) => <String, dynamic>{}));
    }
  }

  Future<bool> addComment(String postId, String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return false;
    if (!_backendOnline) {
      showToast('Sign in to comment');
      return false;
    }
    try {
      final result = await _api.addComment(postId, clean);
      if (_disposed) return false;
      final raw = result['comment'];
      if (raw is Map<String, dynamic>) {
        final comment = CommentItem.fromJson(raw);
        state = state.copyWith(
          comments: {
            ...state.comments,
            postId: [...(state.comments[postId] ?? <CommentItem>[]), comment],
          },
        );
      }
      await loadComments(postId);
      return true;
    } catch (_) {
      showToast('Comment could not be posted');
      return false;
    }
  }

  Future<void> loadComments(String postId) async {
    if (!_backendOnline) return;
    try {
      final result = await _api.getComments(postId);
      if (_disposed) return;
      final comments = (result['comments'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(CommentItem.fromJson)
          .toList();
      state = state.copyWith(comments: {...state.comments, postId: comments});
    } catch (_) {
      showToast('Could not load comments');
    }
  }

  void addPost({
    required String text,
    String? imgPath,
    List<PostMedia> media = const [],
    String? commId,
  }) {
    final post = PostItem(
      id: 'u${DateTime.now().millisecondsSinceEpoch}',
      pid: state.me.id,
      ts: DateTime.now().millisecondsSinceEpoch,
      text: text.trim(),
      imgPath: imgPath,
      media: media,
      comm: (commId != null && commId.isNotEmpty) ? commId : null,
    );
    state = state.copyWith(userPosts: [post, ...state.userPosts]);
    _save();
    if (_backendOnline) {
      unawaited(_uploadAndCreatePost(post));
    } else {
      state = state.copyWith(
        userPosts: state.userPosts.where((p) => p.id != post.id).toList(),
      );
      showToast('Sign in to publish a post');
    }
  }

  Future<void> _uploadAndCreatePost(PostItem post) async {
    try {
      final uploadedMedia = <Map<String, dynamic>>[];
      String? uploadedImgPath = post.imgPath;
      for (final m in post.media) {
        if (m.filePath != null &&
            m.filePath!.isNotEmpty &&
            !m.filePath!.startsWith('/uploads/')) {
          final res = await _api.uploadMedia(m.filePath!);
          final url = res['filePath'] as String?;
          if (url != null) {
            if (m.type == PostMediaType.image &&
                uploadedImgPath == m.filePath) {
              uploadedImgPath = url;
            }
            uploadedMedia.add({
              'type': m.type.name,
              'filePath': url,
              'durationLabel': m.durationLabel,
            });
          }
        } else {
          uploadedMedia.add(m.toJson());
        }
      }
      await _api.createPost(
        text: post.text,
        imgPath: uploadedImgPath,
        commId: post.comm,
        media: uploadedMedia,
      );
      if (_disposed) return;
      final postsRes = await _api.getPosts();
      final posts = (postsRes['posts'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(PostItem.fromJson)
          .toList();
      state = state.copyWith(userPosts: posts);
      _save();
      showToast('Posted for people nearby');
    } catch (_) {
      if (_disposed) return;
      state = state.copyWith(
        userPosts: state.userPosts.where((p) => p.id != post.id).toList(),
      );
      _save();
      showToast('Post could not be published');
    }
  }

  Future<bool> deletePost(String postId) async {
    if (!_backendOnline || postId.startsWith('u')) {
      showToast('Wait for the post to finish publishing');
      return false;
    }
    try {
      await _api.deletePost(postId);
      if (_disposed) return false;
      state = state.copyWith(
        userPosts: state.userPosts.where((p) => p.id != postId).toList(),
      );
      _save();
      showToast('Post deleted');
      return true;
    } catch (_) {
      showToast('Could not delete post');
      return false;
    }
  }

  Future<Map<String, dynamic>?> fetchUserProfile(String personId) async {
    try {
      if (!_backendOnline) return null;
      return await _api.getUser(personId);
    } catch (_) {
      return null;
    }
  }

  Future<void> refreshFeed() async {
    HapticFeedback.lightImpact();
    state = state.copyWith(isRefreshingFeed: true);
    if (_backendOnline) {
      await _syncFromBackend();
      if (_disposed) return;
      state = state.copyWith(isRefreshingFeed: false);
      showToast('Feed synced');
      return;
    }
    state = state.copyWith(isRefreshingFeed: false);
    showToast('Could not refresh. Check your connection.');
  }

  void toggleJoinCommunity(String commId) {
    final next = {...state.joined};
    if (next[commId] == true) {
      next.remove(commId);
    } else {
      next[commId] = true;
      final c = state.communities.where((e) => e.id == commId).firstOrNull;
      if (c != null) showToast('Joined ${c.name}');
    }
    state = state.copyWith(joined: next);
    _save();
    if (_backendOnline) {
      unawaited(
        _api.toggleJoinCommunity(commId).catchError((_) => <String, dynamic>{}),
      );
    }
  }

  void sendCoffeeRequest(
    String personId,
    String kind,
    String slot, {
    String note = '',
  }) {
    final p = personById(personId);
    if (p == null) return;
    final cleanNote = note.trim();
    state = state.copyWith(
      sent: {...state.sent, personId: kind},
      outNotes: {
        ...state.outNotes,
        personId: [kind, slot, cleanNote],
      },
      selectedKind: kind,
      selectedSlot: slot,
    );
    _save();
    showToast('${kindById(kind).label} request sent to ${p.firstName}');
    if (_backendOnline) {
      unawaited(
        _api
            .sendRequest(
              toUserId: personId,
              kind: kind,
              slot: slot,
              note: cleanNote,
            )
            .catchError((_) => <String, dynamic>{}),
      );
    }
  }

  void acceptIncomingRequest(String personId) {
    final note = state.inNotes[personId] ?? const ['coffee', ''];
    final kindAndSlot = note.take(2).toList();
    final nextChat = {...state.chat};
    nextChat.putIfAbsent(personId, () => []);
    HapticFeedback.mediumImpact();
    state = state.copyWith(
      inReq: {...state.inReq, personId: 'ok'},
      accepted: {...state.accepted, personId: true},
      matchWith: personId,
      matchKind: kindAndSlot,
      plans: {...state.plans, personId: kindAndSlot},
      chat: nextChat,
    );
    _save();
    if (_backendOnline) {
      unawaited(
        _api.acceptRequest(personId).catchError((_) => <String, dynamic>{}),
      );
    }
  }

  void declineIncomingRequest(String personId) {
    state = state.copyWith(inReq: {...state.inReq, personId: 'no'});
    _save();
    showToast('Declined quietly. They will not be told.');
    if (_backendOnline) {
      unawaited(
        _api.declineRequest(personId).catchError((_) => <String, dynamic>{}),
      );
    }
  }

  void reschedulePlan(String personId, String slot) {
    final current = state.plans[personId] ?? ['coffee', 'Today 6:00 PM'];
    final kind = current.isNotEmpty ? current[0] : 'coffee';
    state = state.copyWith(
      plans: {
        ...state.plans,
        personId: [kind, slot],
      },
    );
    _save();
    showToast('Plan updated to $slot');
    if (_backendOnline) {
      unawaited(
        _api
            .reschedulePlan(personId, slot)
            .catchError((_) => <String, dynamic>{}),
      );
    }
  }

  void openChat(String personId) {
    _chatPollTimer?.cancel();
    final nextUnread = {...state.unread}..remove(personId);
    final nextChat = {...state.chat};
    nextChat.putIfAbsent(personId, () => []);
    state = state.copyWith(
      activeChatPersonId: personId,
      unread: nextUnread,
      chat: nextChat,
    );
    _save();
    if (_backendOnline) {
      unawaited(_loadChat(personId));
      _chatPollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        if (state.activeChatPersonId == personId) {
          unawaited(_loadChat(personId));
        }
      });
    }
  }

  void _onLiveMessage(Map<String, dynamic> payload) {
    if (_disposed) return;
    final personId = payload['personId'];
    final raw = payload['message'];
    if (personId is! String || raw is! Map) return;
    final message = ChatMessage.fromJson(Map<String, dynamic>.from(raw));
    final messages = [...(state.chat[personId] ?? const <ChatMessage>[])];
    if (message.id == null || !messages.any((m) => m.id == message.id)) {
      messages.add(message);
    }
    final unread = {...state.unread};
    if (state.activeChatPersonId == personId) {
      unawaited(_loadChat(personId));
    } else {
      unread[personId] = true;
    }
    state = state.copyWith(
      chat: {...state.chat, personId: messages},
      chatPreviews: {...state.chatPreviews, personId: message},
      unread: unread,
    );
    _save();
  }

  Future<void> _loadChat(String personId) async {
    try {
      final res = await _api.getMessages(personId);
      if (_disposed) return;
      final msgs = (res['messages'] as List? ?? const [])
          .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
          .toList();
      final ids = msgs.map((message) => message.id).toSet();
      for (final existing in state.chat[personId] ?? const <ChatMessage>[]) {
        if (existing.id != null && !ids.contains(existing.id)) {
          msgs.add(existing);
        }
      }
      state = state.copyWith(chat: {...state.chat, personId: msgs});
      if (msgs.isNotEmpty) {
        state = state.copyWith(
          chatPreviews: {...state.chatPreviews, personId: msgs.last},
        );
      }
      _save();
    } catch (_) {}
  }

  Future<void> _refreshChatThreads() async {
    try {
      final data = await _api.getChats();
      if (_disposed) return;
      final unread = <String, bool>{};
      final chatPreviews = <String, ChatMessage>{};
      for (final raw in data['threads'] as List? ?? const []) {
        final thread = raw as Map<String, dynamic>;
        if (thread['unread'] == true &&
            thread['personId'] != state.activeChatPersonId) {
          unread[thread['personId'] as String] = true;
        }
        final lastMessage = thread['lastMessage'];
        if (lastMessage is Map<String, dynamic>) {
          chatPreviews[thread['personId'] as String] = ChatMessage.fromJson(
            lastMessage,
          );
        }
      }
      state = state.copyWith(unread: unread, chatPreviews: chatPreviews);
      _save();
    } catch (_) {}
  }

  void closeChat() {
    _chatPollTimer?.cancel();
    state = state.copyWith(activeChatPersonId: null);
  }

  Future<bool> sendChatMessage(String personId, String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return false;
    if (!_backendOnline) {
      showToast('Connect to send a message');
      return false;
    }
    HapticFeedback.selectionClick();
    try {
      final response = await _api.sendMessage(personId, clean);
      if (_disposed) return false;
      final raw = response['message'];
      if (raw is! Map<String, dynamic>) {
        throw const FormatException('Missing saved message');
      }
      final message = ChatMessage.fromJson(raw);
      final currentMsgs = [...(state.chat[personId] ?? const <ChatMessage>[])];
      if (message.id == null || !currentMsgs.any((m) => m.id == message.id)) {
        currentMsgs.add(message);
      }
      state = state.copyWith(
        chat: {...state.chat, personId: currentMsgs},
        chatPreviews: {...state.chatPreviews, personId: message},
        isTyping: false,
      );
      _save();
      return true;
    } catch (_) {
      if (!_disposed) showToast('Message could not be sent');
      return false;
    }
  }

  void toggleVisibleOnRadar() {
    final next = !state.visibleOnRadar;
    state = state.copyWith(visibleOnRadar: next);
    _save();
    showToast(
      next ? 'You are visible on the radar' : 'You are hidden from the radar',
    );
    if (_backendOnline) {
      unawaited(
        _api
            .updateMe({'visibleOnRadar': next})
            .catchError((_) => <String, dynamic>{}),
      );
    }
  }

  void toggleSocShowOnlyAfterCoffee() {
    final next = !state.socShowOnlyAfterCoffee;
    state = state.copyWith(socShowOnlyAfterCoffee: next);
    _save();
    if (_backendOnline) {
      unawaited(
        _api
            .updateMe({'socShowOnlyAfterCoffee': next})
            .catchError((_) => <String, dynamic>{}),
      );
    }
  }

  void submitReport(String details) {
    final clean = details.trim();
    if (clean.isEmpty) return;
    showToast('Report sent. Thank you!');
    if (_backendOnline) {
      unawaited(
        _api.submitReport(clean).catchError((_) => <String, dynamic>{}),
      );
    }
  }

  void showNotification(AppNotificationData data) {
    _notifTimer?.cancel();
    HapticFeedback.mediumImpact();
    state = state.copyWith(currentNotification: data);
    _notifTimer = Timer(const Duration(milliseconds: 4800), () {
      if (_disposed) return;
      state = state.copyWith(currentNotification: null);
    });
  }

  void dismissNotification() {
    _notifTimer?.cancel();
    state = state.copyWith(currentNotification: null);
  }

  void showToast(String message) {
    _toastTimer?.cancel();
    state = state.copyWith(currentToast: message);
    _toastTimer = Timer(const Duration(milliseconds: 2200), () {
      if (_disposed) return;
      state = state.copyWith(currentToast: null);
    });
  }

  Future<void> signOut() async {
    _chatPollTimer?.cancel();
    _liveChat.disconnect();
    clearLivePeople();
    _notifTimer?.cancel();
    _toastTimer?.cancel();

    try {
      await _api.signOut();
    } catch (_) {
      // Ignore network errors so local logout always completes
    }
    _backendOnline = false;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_storageKey);
    if (_disposed) return;

    state = AppState(route: AppRoute.onboard);
    showToast('Signed out');
  }

  Future<void> resetAll() async {
    _chatPollTimer?.cancel();
    _liveChat.disconnect();
    clearLivePeople();
    try {
      await _api.signOut();
    } catch (_) {}
    _backendOnline = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_storageKey);
    if (_disposed) return;
    state = AppState(route: AppRoute.splash);
  }
}

final appProvider = NotifierProvider<AppNotifier, AppState>(AppNotifier.new);
