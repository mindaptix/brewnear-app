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
import '../services/push_service.dart';
import '../services/time_slots.dart';

enum AppRoute { splash, onboard, setup, signIn, main }

const Object _unset = Object();

class AppState {
  final AppRoute route;
  final int mainTab; // 0: Home, 1: Nearby, 2: Requests, 3: Profile (me)

  final UserProfile me;
  final bool onboarded;
  final bool showHomeSkeleton;
  final bool isRefreshingFeed;

  // Onboarding & setup steps
  final int obSlide;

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
  final Map<String, String> sent; // personId -> kind
  final Map<String, List<String>> outNotes; // personId -> [kind, slot, note]
  final Map<String, String> inReq; // personId -> 'wait'|'ok'|'no'
  final Map<String, List<String>> inNotes;
  final Map<String, bool> accepted;
  final Map<String, MeetPlan> plans;

  // Match celebration context
  final String matchWith;

  // Feed, Likes, Comments, Communities
  final List<PostItem> userPosts;

  /// Where the next page of the feed starts; null when all posts are loaded.
  final String? postsNext;
  final bool loadingMorePosts;
  final Map<String, bool> liked;
  final Map<String, bool> saved;
  final Map<String, List<CommentItem>> comments;
  final Map<String, bool> joined;
  final List<BlockedPerson> blocked;

  // Chat & Inbox
  final Map<String, List<ChatMessage>> chat;
  final Map<String, bool> unread;
  final Map<String, bool> online;
  final String? activeChatPersonId;

  // Privacy & Settings
  final bool visibleOnRadar;
  final bool socShowOnlyAfterCoffee;

  // Current Location (prompted on every app entry)
  final String? currentLocationName;
  final double? latitude;
  final double? longitude;
  final bool locationPromptedThisSession;

  /// True while the last sync did not fully succeed.
  final bool offline;

  /// Whether the server can send reset and verification codes.
  final bool emailEnabled;

  // UI Overlays
  final AppNotificationData? currentNotification;
  final String? currentToast;

  AppState({
    this.route = AppRoute.splash,
    this.mainTab = 0,
    UserProfile? me,
    this.onboarded = false,
    this.showHomeSkeleton = false,
    this.isRefreshingFeed = false,
    this.obSlide = 0,
    this.roleFilter = 'All',
    this.nearbyRadiusMeters = 500,
    this.nearbyPeople = const [],
    this.communities = const [],
    this.isScanningNearby = false,
    this.nearbyError,
    this.reqTab = 'in',
    this.selectedKind = 'coffee',
    this.sent = const {},
    this.outNotes = const {},
    this.inReq = const {},
    this.inNotes = const {},
    this.accepted = const {},
    this.plans = const {},
    this.matchWith = '',
    this.userPosts = const [],
    this.postsNext,
    this.loadingMorePosts = false,
    this.liked = const {},
    this.saved = const {},
    this.comments = const {},
    this.joined = const {},
    this.blocked = const [],
    Map<String, List<ChatMessage>>? chat,
    this.unread = const {},
    this.online = const {},
    this.activeChatPersonId,
    this.visibleOnRadar = true,
    this.socShowOnlyAfterCoffee = true,
    this.currentLocationName,
    this.latitude,
    this.longitude,
    this.locationPromptedThisSession = false,
    this.offline = false,
    this.emailEnabled = false,
    this.currentNotification,
    this.currentToast,
  }) : me = me ?? UserProfile(),
       chat = chat ?? defaultChat;

  static const Map<String, List<ChatMessage>> defaultChat = {};

  /// True when a new coffee request to this person makes sense.
  bool canAsk(String personId) =>
      sent[personId] == null && plans[personId]?.upcoming != true;

  int get pendingReceivedCount => inReq.values.where((v) => v == 'wait').length;
  int get unreadChatsCount => unread.length;
  List<PostItem> get allPosts => userPosts;
  bool get hasLocation => latitude != null && longitude != null;
  String get activeLocationName =>
      (currentLocationName != null && currentLocationName!.isNotEmpty)
      ? currentLocationName!
      : (hasLocation ? 'your area' : 'Location not set');

  AppState copyWith({
    AppRoute? route,
    int? mainTab,
    UserProfile? me,
    bool? onboarded,
    bool? showHomeSkeleton,
    bool? isRefreshingFeed,
    int? obSlide,
    String? roleFilter,
    int? nearbyRadiusMeters,
    List<Person>? nearbyPeople,
    List<Community>? communities,
    bool? isScanningNearby,
    Object? nearbyError = _unset,
    String? reqTab,
    String? selectedKind,
    Map<String, String>? sent,
    Map<String, List<String>>? outNotes,
    Map<String, String>? inReq,
    Map<String, List<String>>? inNotes,
    Map<String, bool>? accepted,
    Map<String, MeetPlan>? plans,
    String? matchWith,
    List<PostItem>? userPosts,
    Object? postsNext = _unset,
    bool? loadingMorePosts,
    Map<String, bool>? liked,
    Map<String, bool>? saved,
    Map<String, List<CommentItem>>? comments,
    Map<String, bool>? joined,
    List<BlockedPerson>? blocked,
    Map<String, List<ChatMessage>>? chat,
    Map<String, bool>? unread,
    Map<String, bool>? online,
    Object? activeChatPersonId = _unset,
    bool? visibleOnRadar,
    bool? socShowOnlyAfterCoffee,
    Object? currentLocationName = _unset,
    Object? latitude = _unset,
    Object? longitude = _unset,
    bool? locationPromptedThisSession,
    bool? offline,
    bool? emailEnabled,
    Object? currentNotification = _unset,
    Object? currentToast = _unset,
  }) {
    return AppState(
      route: route ?? this.route,
      mainTab: mainTab ?? this.mainTab,
      me: me ?? this.me,
      onboarded: onboarded ?? this.onboarded,
      showHomeSkeleton: showHomeSkeleton ?? this.showHomeSkeleton,
      isRefreshingFeed: isRefreshingFeed ?? this.isRefreshingFeed,
      obSlide: obSlide ?? this.obSlide,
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
      sent: sent ?? this.sent,
      outNotes: outNotes ?? this.outNotes,
      inReq: inReq ?? this.inReq,
      inNotes: inNotes ?? this.inNotes,
      accepted: accepted ?? this.accepted,
      plans: plans ?? this.plans,
      matchWith: matchWith ?? this.matchWith,
      userPosts: userPosts ?? this.userPosts,
      postsNext: identical(postsNext, _unset)
          ? this.postsNext
          : postsNext as String?,
      loadingMorePosts: loadingMorePosts ?? this.loadingMorePosts,
      liked: liked ?? this.liked,
      saved: saved ?? this.saved,
      comments: comments ?? this.comments,
      joined: joined ?? this.joined,
      blocked: blocked ?? this.blocked,
      chat: chat ?? this.chat,
      unread: unread ?? this.unread,
      online: online ?? this.online,
      activeChatPersonId: identical(activeChatPersonId, _unset)
          ? this.activeChatPersonId
          : activeChatPersonId as String?,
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
      offline: offline ?? this.offline,
      emailEnabled: emailEnabled ?? this.emailEnabled,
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
  static const List<int> _retrySeconds = [3, 10, 30, 60];

  Timer? _notifTimer;
  Timer? _toastTimer;
  Timer? _chatPollTimer;
  Timer? _retryTimer;
  int _retryCount = 0;
  int _nearbyScanGeneration = 0;

  /// Changes at every sign-in and sign-out, so late answers are dropped.
  int _session = 0;
  Future<bool>? _activeSync;

  /// The next feed page replaces older posts instead of joining them.
  bool _resetFeed = false;
  late ApiClient _api;
  final LiveChatService _liveChat = LiveChatService();
  final PushService _push = PushService();
  bool _disposed = false;

  /// True while a saved sign-in exists, whether or not the network works.
  bool _signedIn = false;

  /// Something to open once the data for it has loaded.
  VoidCallback? _afterSync;

  // Navigation callbacks for notification taps and shared links
  void Function(String personId)? onOpenChatFromNotif;
  void Function(PostItem post)? onOpenPostFromLink;
  void Function(Person person)? onOpenPersonFromLink;

  bool get signedIn => _signedIn;

  @override
  AppState build() {
    _disposed = false;
    _api = ref.read(apiClientProvider);
    ref.onDispose(() {
      _disposed = true;
      _notifTimer?.cancel();
      _toastTimer?.cancel();
      _chatPollTimer?.cancel();
      _retryTimer?.cancel();
      _liveChat.disconnect();
      _push.dispose();
    });
    Future.microtask(init);
    return AppState();
  }

  Future<void> init() async {
    unawaited(_loadConfig());
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_disposed) return;
      if (prefs.getString(_tokenKey)?.isNotEmpty != true) {
        await prefs.remove(_storageKey);
        unawaited(_loadBuildings());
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
          visibleOnRadar: data['visible'] as bool?,
          currentLocationName: data['locationName'],
          latitude: data['latitude'],
          longitude: data['longitude'],
          socShowOnlyAfterCoffee: data['socShow'] as bool?,
          sent: _stringMap(data['sent']),
          outNotes: _listMap(data['outNotes']),
          inReq: _stringMap(data['inReq']),
          inNotes: _listMap(data['inNotes']),
          accepted: _boolMap(data['accepted']),
          liked: _boolMap(data['liked']),
          saved: _boolMap(data['saved']),
          joined: _boolMap(data['joined']),
          unread: _boolMap(data['unread']),
          plans: data['plans'] is Map
              ? {
                  // Older versions kept a list here; the next sync replaces it.
                  for (final e in (data['plans'] as Map).entries)
                    if (e.value is Map<String, dynamic>)
                      e.key as String: MeetPlan.fromJson(
                        e.value as Map<String, dynamic>,
                      ),
                }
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
        );
      }
    } catch (_) {
      // Ignore corrupted state and use defaults
    }
    if (_disposed) return;
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (_disposed || token == null || token.isEmpty) return;
    _startSession(token);
    unawaited(sync());
  }

  static Map<String, String>? _stringMap(Object? raw) =>
      raw is Map ? Map<String, String>.from(raw) : null;

  static Map<String, bool>? _boolMap(Object? raw) =>
      raw is Map ? Map<String, bool>.from(raw) : null;

  static Map<String, List<String>>? _listMap(Object? raw) => raw is Map
      ? raw.map((k, v) => MapEntry(k as String, List<String>.from(v as List)))
      : null;

  Future<void> _loadConfig() async {
    try {
      final config = await _api.getConfig();
      if (_disposed) return;
      state = state.copyWith(emailEnabled: config['emailEnabled'] == true);
    } catch (_) {
      // Email features stay hidden until the server says they work.
    }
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

  void _startSession(String token) {
    _session++;
    _signedIn = true;
    _api.token = token;
    _liveChat.connect(
      token: token,
      onEvent: _onLiveEvent,
      onReconnect: () {
        final personId = state.activeChatPersonId;
        if (personId != null) unawaited(_loadChat(personId));
      },
    );
    unawaited(_push.start(_api, onOpen: _onPushOpened));
  }

  /// Drops everything about the signed-in person from memory and disk.
  Future<void> _endSession() async {
    _session++;
    _signedIn = false;
    _activeSync = null;
    _afterSync = null;
    _retryCount = 0;
    _retryTimer?.cancel();
    _chatPollTimer?.cancel();
    _notifTimer?.cancel();
    _toastTimer?.cancel();
    _liveChat.disconnect();
    _api.token = null;
    clearLivePeople();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_storageKey);
  }

  AppState _freshState(AppRoute route) => AppState(
    route: route,
    emailEnabled: state.emailEnabled,
    locationPromptedThisSession: false,
  );

  Future<void> _sessionExpired() async {
    if (!_signedIn) return;
    await _endSession();
    if (_disposed) return;
    onSessionEnded?.call();
    state = _freshState(AppRoute.signIn);
    showToast('Please sign in again');
  }

  /// Closes any open screens when the person is signed out.
  VoidCallback? onSessionEnded;

  /// Registers push again, for example after the permission was given.
  void registerPush() {
    if (_signedIn) unawaited(_push.start(_api, onOpen: _onPushOpened));
  }

  /// Loads everything from the server. Parts that fail keep their old data,
  /// and the sync runs again by itself until it succeeds.
  Future<bool> sync() => _activeSync ??= _runSync().whenComplete(() {
    _activeSync = null;
  });

  /// Loads the feed again from the top, for example at a new location.
  Future<bool> _reloadFeed() {
    _resetFeed = true;
    final running = _activeSync;
    return running == null ? sync() : running.then((_) => sync());
  }

  Future<bool> _runSync() async {
    if (!_signedIn) return false;
    final session = _session;
    _retryTimer?.cancel();
    var complete = true;
    var expired = false;

    Future<Map<String, dynamic>?> part(
      Future<Map<String, dynamic>> request,
    ) async {
      try {
        return await request;
      } catch (error) {
        complete = false;
        if (error is ApiException && error.statusCode == 401) expired = true;
        return null;
      }
    }

    final resetFeed = _resetFeed;
    _resetFeed = false;
    unawaited(_loadBuildings());
    final results = await Future.wait([
      part(_api.getMe()),
      part(_api.getRequests()),
      part(_api.getUpcomingPlans()),
      part(_api.getPosts()),
      part(_api.getCommunities()),
      part(
        _api.getNearby(
          lat: state.latitude,
          lng: state.longitude,
          radiusMeters: state.nearbyRadiusMeters,
        ),
      ),
      part(_api.getChats()),
    ]);
    if (_disposed || session != _session) return false;
    if (expired) {
      await _sessionExpired();
      return false;
    }

    final [me, requests, plans, posts, communities, nearby, chats] = results;
    try {
      if (me != null) _applyMe(me);
      if (requests != null) _applyRequests(requests);
      if (plans != null) _applyPlans(plans);
      if (posts != null) _applyPosts(posts, reset: resetFeed);
      if (communities != null) _applyCommunities(communities);
      if (nearby != null) {
        state = state.copyWith(
          nearbyPeople: _people(nearby['people']),
          nearbyError: null,
        );
      }
      if (chats != null) _applyChats(chats);
    } catch (_) {
      complete = false;
    }

    state = state.copyWith(offline: !complete);
    unawaited(_save());
    if (complete) {
      _retryCount = 0;
      final open = _afterSync;
      _afterSync = null;
      open?.call();
    } else {
      final wait =
          _retrySeconds[_retryCount.clamp(0, _retrySeconds.length - 1)];
      _retryCount++;
      _retryTimer = Timer(Duration(seconds: wait), () => unawaited(sync()));
    }
    return complete;
  }

  /// Called when the app comes back to the front.
  void resume() {
    if (!_signedIn) {
      unawaited(_loadConfig());
      return;
    }
    _retryCount = 0;
    unawaited(sync());
  }

  List<Person> _people(Object? raw) {
    final people = (raw as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(Person.fromJson)
        .toList();
    setLivePeople(people);
    return people;
  }

  void _applyMe(Map<String, dynamic> data) {
    state = state.copyWith(
      me: UserProfile.fromJson(data),
      onboarded: true,
      visibleOnRadar: data['visibleOnRadar'] as bool?,
      socShowOnlyAfterCoffee: data['socShowOnlyAfterCoffee'] as bool?,
      currentLocationName: data['currentLocationName'],
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
    );
  }

  static List<String> _noteOf(Map<String, dynamic> m) => [
    m['kind'] as String? ?? 'coffee',
    m['slot'] as String? ?? '',
    m['note'] as String? ?? '',
    m['place'] as String? ?? '',
  ];

  void _applyRequests(Map<String, dynamic> data) {
    final inReq = <String, String>{};
    final inNotes = <String, List<String>>{};
    final sent = <String, String>{};
    final outNotes = <String, List<String>>{};
    for (final m
        in (data['incoming'] as List? ?? const [])
            .whereType<Map<String, dynamic>>()) {
      _people([m['person']]);
      final pid = m['personId'] as String;
      inReq[pid] = m['status'] as String? ?? 'wait';
      inNotes[pid] = _noteOf(m);
    }
    for (final m
        in (data['outgoing'] as List? ?? const [])
            .whereType<Map<String, dynamic>>()) {
      _people([m['person']]);
      // Accepted ones are plans now.
      if (m['status'] == 'ok') continue;
      final pid = m['personId'] as String;
      sent[pid] = m['kind'] as String? ?? 'coffee';
      outNotes[pid] = _noteOf(m);
    }
    state = state.copyWith(
      inReq: inReq,
      inNotes: inNotes,
      sent: sent,
      outNotes: outNotes,
    );
  }

  void _applyPlans(Map<String, dynamic> data) {
    final accepted = <String, bool>{};
    final plans = <String, MeetPlan>{};
    for (final m
        in (data['plans'] as List? ?? const [])
            .whereType<Map<String, dynamic>>()) {
      _people([m['person']]);
      final pid = m['personId'] as String;
      accepted[pid] = true;
      plans[pid] = MeetPlan.fromJson(m);
    }
    state = state.copyWith(accepted: accepted, plans: plans);
  }

  /// Reads posts from an answer and keeps which ones are liked and saved.
  List<PostItem> _readPosts(Object? raw) {
    final liked = {...state.liked};
    final saved = {...state.saved};
    final posts = <PostItem>[];
    for (final m
        in (raw as List? ?? const []).whereType<Map<String, dynamic>>()) {
      final isLiked = m['isLiked'] == true;
      // The screens add this person's own like, so keep it out of the count.
      final post = PostItem.fromJson({
        ...m,
        'likes': (m['likes'] as int? ?? 0) - (isLiked ? 1 : 0),
      });
      posts.add(post);
      isLiked ? liked[post.id] = true : liked.remove(post.id);
      m['isSaved'] == true ? saved[post.id] = true : saved.remove(post.id);
    }
    state = state.copyWith(liked: liked, saved: saved);
    return posts;
  }

  void _applyPosts(Map<String, dynamic> data, {bool reset = false}) {
    final page = _readPosts(data['posts']);
    var next = data['next'] as String?;
    // Keep posts that are still uploading at the top.
    final uploading = state.userPosts.where((p) => p.isUploading);
    final loaded = state.userPosts.where((p) => !p.isUploading).toList();
    // Keep older pages too, so the list does not jump while someone reads it.
    var older = const <PostItem>[];
    if (!reset && next != null) {
      final overlap = loaded.indexWhere((p) => p.id == page.last.id);
      if (overlap >= 0 && overlap + 1 < loaded.length) {
        older = loaded.sublist(overlap + 1);
        next = state.postsNext;
      }
    }
    state = state.copyWith(
      userPosts: [...uploading, ...page, ...older],
      postsNext: next,
    );
  }

  Future<void> loadMorePosts() async {
    final before = state.postsNext;
    if (before == null || state.loadingMorePosts || !_signedIn) return;
    final session = _session;
    state = state.copyWith(loadingMorePosts: true);
    try {
      final data = await _api.getPosts(before: before);
      if (_disposed || session != _session) return;
      // A refresh may have started the list again in the meantime.
      if (state.postsNext == before) {
        final known = state.userPosts.map((p) => p.id).toSet();
        final more = _readPosts(data['posts']);
        state = state.copyWith(
          userPosts: [
            ...state.userPosts,
            ...more.where((p) => !known.contains(p.id)),
          ],
          postsNext: data['next'],
        );
      }
    } catch (error) {
      if (!_disposed && session == _session) showToast(_reason(error));
    } finally {
      if (!_disposed && session == _session) {
        state = state.copyWith(loadingMorePosts: false);
      }
    }
  }

  /// Posts outside the home feed. Null when they could not be loaded.
  Future<({List<PostItem> posts, String? next})?> fetchPosts({
    String? communityId,
    bool savedOnly = false,
    String? before,
  }) async {
    final data = await _change(
      () => _api.getPosts(
        communityId: communityId,
        savedOnly: savedOnly,
        before: before,
      ),
      failed: 'Could not load posts.',
    );
    if (data == null) return null;
    return (posts: _readPosts(data['posts']), next: data['next'] as String?);
  }

  void _applyCommunities(Map<String, dynamic> data) {
    final raw = (data['communities'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    state = state.copyWith(
      communities: raw.map(Community.fromJson).toList(),
      joined: {
        for (final m in raw)
          if (m['joined'] == true) m['id'] as String: true,
      },
    );
  }

  void _applyChats(Map<String, dynamic> data) {
    final unread = <String, bool>{};
    final chat = {...state.chat};
    for (final thread
        in (data['threads'] as List? ?? const [])
            .whereType<Map<String, dynamic>>()) {
      final pid = thread['personId'] as String;
      if (thread['unread'] == true && pid != state.activeChatPersonId) {
        unread[pid] = true;
      }
      final last = thread['lastMessage'];
      if (last is Map<String, dynamic> && (chat[pid] ?? const []).isEmpty) {
        chat[pid] = [ChatMessage.fromJson(last)];
      }
    }
    state = state.copyWith(unread: unread, chat: chat);
  }

  Future<void> _save() async {
    if (!_signedIn) return;
    final session = _session;
    try {
      final payload = jsonEncode({
        'me': state.me.toJson(),
        'onboarded': state.onboarded,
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
        'saved': state.saved,
        'joined': state.joined,
        'unread': state.unread,
        'plans': state.plans.map((k, v) => MapEntry(k, v.toJson())),
        'posts': state.userPosts
            .where((e) => !e.isUploading)
            .take(40)
            .map((e) => e.toJson())
            .toList(),
        'cmts': state.comments.map(
          (k, v) => MapEntry(k, v.map((c) => c.toJson()).toList()),
        ),
        'chat': state.chat.map(
          (k, v) => MapEntry(k, v.map((m) => m.toJson()).toList()),
        ),
      });
      final prefs = await SharedPreferences.getInstance();
      if (session == _session) await prefs.setString(_storageKey, payload);
    } catch (_) {}
  }

  static String _reason(Object error) => error is ApiException
      ? error.message
      : 'Something went wrong. Try again.';

  /// Runs a change on the server and says so when it did not go through.
  /// Nothing is shown as done before the server has accepted it.
  Future<Map<String, dynamic>?> _change(
    Future<Object?> Function() request, {
    required String failed,
  }) async {
    if (!_signedIn) {
      showToast('Please sign in first');
      return null;
    }
    final session = _session;
    try {
      final result = await request();
      if (_disposed || session != _session) return null;
      return result is Map<String, dynamic> ? result : <String, dynamic>{};
    } catch (error) {
      if (_disposed || session != _session) return null;
      if (error is ApiException && error.statusCode == 401) {
        await _sessionExpired();
      } else {
        showToast('$failed ${_reason(error)}');
      }
      return null;
    }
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
    } else if (idx == 2) {
      unawaited(sync());
    }
  }

  Future<void> scanNearby({String? role}) async {
    final generation = ++_nearbyScanGeneration;
    final activeRole = role ?? state.roleFilter;
    final radiusMeters = state.nearbyRadiusMeters;
    state = state.copyWith(isScanningNearby: true, nearbyError: null);

    List<Person>? fetched;
    String? problem;
    final scanDelay = Future<void>.delayed(const Duration(milliseconds: 950));
    try {
      if (!_signedIn) throw const ApiException(401, 'Please sign in first.');
      final res = await _api.getNearby(
        role: activeRole,
        radiusMeters: radiusMeters,
        lat: state.latitude,
        lng: state.longitude,
      );
      if (_disposed) return;
      fetched = _people(res['people']);
    } catch (error) {
      problem = '${_reason(error)} Tap the radar to retry.';
    }

    await scanDelay;
    if (_disposed || generation != _nearbyScanGeneration) return;
    state = state.copyWith(
      isScanningNearby: false,
      nearbyPeople: fetched ?? state.nearbyPeople,
      nearbyError: problem,
    );
  }

  void setReqTab(String key) {
    state = state.copyWith(reqTab: key);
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
      state = state.copyWith(route: AppRoute.setup);
    }
  }

  void skipToSetup() {
    state = state.copyWith(route: AppRoute.setup);
  }

  void openSignIn() {
    unawaited(_loadConfig());
    state = state.copyWith(route: AppRoute.signIn);
  }

  void backFromSignIn() {
    state = state.copyWith(route: AppRoute.onboard);
  }

  Future<void> _enter(Map<String, dynamic> data) async {
    final token = data['token'] as String?;
    if (token == null || token.isEmpty) {
      throw const ApiException(0, 'The server did not sign you in. Try again.');
    }
    clearLivePeople();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    _startSession(token);
    state = _freshState(AppRoute.main);
    _applyMe(data['user'] as Map<String, dynamic>);
  }

  Future<void> signIn(String email, String password) async {
    await _enter(await _api.login(email.trim(), password));
    await sync();
  }

  Future<void> requestPasswordReset(String email) =>
      _api.forgotPassword(email.trim());

  Future<void> resetPassword(String email, String code, String password) async {
    await _enter(await _api.resetPassword(email.trim(), code.trim(), password));
    showToast('Password changed');
    await sync();
  }

  Future<void> register({
    required String email,
    required String password,
    required String name,
    required String role,
    required String co,
    required String bio,
    required bool acceptedTerms,
  }) async {
    final photo = state.me.photoPath;
    await _enter(
      await _api.register(
        email: email.trim(),
        password: password,
        name: name.trim(),
        role: role.trim(),
        co: co.trim(),
        bio: bio.trim(),
        buildingIndex: 0,
        acceptedTerms: acceptedTerms,
      ),
    );
    showToast('Profile ready');
    if (photo.isNotEmpty) await updateProfilePhoto(photo);
    await sync();
  }

  Future<bool> sendVerifyCode() async {
    final sent = await _change(_api.sendVerifyCode, failed: 'Code not sent.');
    return sent != null;
  }

  Future<bool> verifyEmail(String code) async {
    final done = await _change(
      () => _api.verifyEmail(code.trim()),
      failed: 'Not verified.',
    );
    if (done == null) return false;
    state = state.copyWith(me: state.me.copyWith(emailVerified: true));
    unawaited(_save());
    showToast('Email verified');
    return true;
  }

  void openEditProfile() {
    state = state.copyWith(route: AppRoute.setup);
  }

  /// Saves profile fields and keeps what the server stored.
  Future<bool> _updateMe(
    Map<String, dynamic> fields, {
    required String failed,
  }) async {
    final data = await _change(() => _api.updateMe(fields), failed: failed);
    if (data == null) return false;
    final coffees = state.me.coffees;
    _applyMe(data);
    state = state.copyWith(me: state.me.copyWith(coffees: coffees));
    unawaited(_save());
    return true;
  }

  Future<void> acceptTerms() async {
    final data = await _change(_api.acceptTerms, failed: 'Not saved.');
    if (data == null) return;
    final coffees = state.me.coffees;
    _applyMe(data);
    state = state.copyWith(me: state.me.copyWith(coffees: coffees));
    unawaited(_save());
  }

  Future<bool> saveProfile(Map<String, dynamic> fields) async {
    final saved = await _updateMe(fields, failed: 'Profile not saved.');
    if (!saved) return false;
    state = state.copyWith(route: AppRoute.main, mainTab: 3);
    showToast('Profile updated');
    return true;
  }

  Future<void> updateProfilePhoto(String path) async {
    final before = state.me.photoPath;
    state = state.copyWith(me: state.me.copyWith(photoPath: path));
    if (!_signedIn) return; // Uploaded together with the new account.
    final result = await _change(
      () async => {'url': await _api.uploadProfilePhoto(path)},
      failed: 'Photo not uploaded.',
    );
    if (_disposed || !_signedIn) return;
    final url = result?['url'] as String?;
    state = state.copyWith(me: state.me.copyWith(photoPath: url ?? before));
    if (url != null) showToast('Photo updated');
    unawaited(_save());
  }

  Future<bool> setBuilding(int idx) async {
    final building = buildingByIndex(idx);
    final lat = building.latitude;
    final lng = building.longitude;
    if (lat == null || lng == null) {
      showToast('This building has no location yet');
      return false;
    }
    return setCurrentLocation(name: building.name, lat: lat, lng: lng);
  }

  void markLocationPrompted() {
    if (!state.locationPromptedThisSession) {
      state = state.copyWith(locationPromptedThisSession: true);
    }
  }

  /// About 100 m, so the exact spot never leaves the phone.
  static double _coarse(double value) => (value * 1000).roundToDouble() / 1000;

  Future<bool> setCurrentLocation({
    required String name,
    required double lat,
    required double lng,
  }) async {
    final data = await _change(
      () => _api.updateLocation(
        latitude: _coarse(lat),
        longitude: _coarse(lng),
        currentLocationName: name,
      ),
      failed: 'Location not saved.',
    );
    if (data == null) return false;
    state = state.copyWith(
      currentLocationName: name,
      latitude: _coarse(lat),
      longitude: _coarse(lng),
      locationPromptedThisSession: true,
    );
    unawaited(_save());
    unawaited(scanNearby());
    unawaited(_reloadFeed());
    showToast('Location set to $name');
    return true;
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
      if (lat == null || lng == null || !_signedIn) return const [];
      final res = await _api.getNearbyPlaces(
        lat: _coarse(lat),
        lng: _coarse(lng),
      );
      return (res['places'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<Map<String, dynamic>>> searchRealPlaces(String query) async {
    try {
      if (query.trim().length < 2 || !_signedIn) return const [];
      final res = await _api.searchPlaces(query);
      return (res['places'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();
    } catch (error) {
      showToast(_reason(error));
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
          return 'Location permission denied. Allow access or search for a place.';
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

      var label = 'Current area';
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
          if (parts.isNotEmpty) label = parts.join(', ');
        }
      } catch (_) {
        // The area name is optional.
      }

      if (_disposed) return null;
      final saved = await setCurrentLocation(
        name: label,
        lat: pos.latitude,
        lng: pos.longitude,
      );
      return saved ? null : 'Your location could not be saved. Try again.';
    } catch (e) {
      return 'Could not get current location. Try again or search for a place.';
    }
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
    const steps = [100, 250, 500, 750, 1000];
    final index = steps.indexOf(state.nearbyRadiusMeters);
    setNearbyRadius(steps[(index + 1) % steps.length]);
  }

  static Map<String, bool> _withFlag(
    Map<String, bool> flags,
    String id,
    bool on,
  ) => on ? {...flags, id: true} : ({...flags}..remove(id));

  /// Shows a like at once and takes it back if the server did not get it.
  Future<void> toggleLike(String postId) async {
    if (postId.startsWith('u')) return;
    final nowLiked = !(state.liked[postId] ?? false);
    if (nowLiked) HapticFeedback.lightImpact();
    state = state.copyWith(liked: _withFlag(state.liked, postId, nowLiked));
    final result = await _change(
      () => _api.toggleLike(postId),
      failed: 'Like not saved.',
    );
    if (_disposed || !_signedIn) return;
    final actual = result == null ? !nowLiked : result['liked'] == true;
    state = state.copyWith(liked: _withFlag(state.liked, postId, actual));
    unawaited(_save());
  }

  Future<void> toggleSave(String postId) async {
    if (postId.startsWith('u')) return;
    final nowSaved = !(state.saved[postId] ?? false);
    state = state.copyWith(saved: _withFlag(state.saved, postId, nowSaved));
    final result = await _change(
      () => _api.toggleSave(postId),
      failed: 'Post not saved.',
    );
    if (_disposed || !_signedIn) return;
    final actual = result == null ? !nowSaved : result['saved'] == true;
    state = state.copyWith(saved: _withFlag(state.saved, postId, actual));
    if (result != null) showToast(actual ? 'Post saved' : 'Removed from saved');
    unawaited(_save());
  }

  Future<bool> addComment(String postId, String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return false;
    final result = await _change(
      () => _api.addComment(postId, clean),
      failed: 'Comment not posted.',
    );
    if (result == null) return false;
    final raw = result['comment'];
    if (raw is Map<String, dynamic>) {
      state = state.copyWith(
        comments: {
          ...state.comments,
          postId: [
            ...(state.comments[postId] ?? <CommentItem>[]),
            CommentItem.fromJson(raw),
          ],
        },
      );
    }
    await loadComments(postId);
    return true;
  }

  Future<bool> deleteComment(String postId, String commentId) async {
    final done = await _change(() async {
      await _api.deleteComment(postId, commentId);
      return null;
    }, failed: 'Comment not deleted.');
    if (done == null) return false;
    state = state.copyWith(
      comments: {
        ...state.comments,
        postId: (state.comments[postId] ?? const <CommentItem>[])
            .where((c) => c.id != commentId)
            .toList(),
      },
    );
    unawaited(_save());
    showToast('Comment deleted');
    return true;
  }

  Future<void> loadComments(String postId) async {
    final result = await _change(
      () => _api.getComments(postId),
      failed: 'Could not load comments.',
    );
    if (result == null) return;
    final comments = (result['comments'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(CommentItem.fromJson)
        .toList();
    state = state.copyWith(comments: {...state.comments, postId: comments});
  }

  void addPost({
    required String text,
    String? imgPath,
    List<PostMedia> media = const [],
    String? commId,
  }) {
    if (!_signedIn) {
      showToast('Please sign in first');
      return;
    }
    if ((commId ?? '').isEmpty && !state.hasLocation) {
      showToast('Set your location first, so people nearby can see it');
      return;
    }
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
    showToast('Posting…');
    unawaited(_uploadAndCreatePost(post));
  }

  Future<void> _uploadAndCreatePost(PostItem post) async {
    final created = await _change(() async {
      final uploadedMedia = <Map<String, dynamic>>[];
      String? uploadedImgPath = post.imgPath;
      for (final m in post.media) {
        final path = m.filePath;
        if (path == null || path.isEmpty || path.startsWith('/uploads/')) {
          uploadedMedia.add(m.toJson());
          continue;
        }
        final url = (await _api.uploadMedia(path))['filePath'] as String?;
        if (url == null) {
          throw const ApiException(0, 'The photo or video did not upload.');
        }
        if (uploadedImgPath == path) uploadedImgPath = url;
        uploadedMedia.add({
          'type': m.type.name,
          'filePath': url,
          'durationLabel': m.durationLabel,
        });
      }
      return _api.createPost(
        text: post.text,
        imgPath: uploadedImgPath,
        commId: post.comm,
        media: uploadedMedia,
      );
    }, failed: 'Not posted.');
    if (_disposed || !_signedIn) return;
    state = state.copyWith(
      userPosts: state.userPosts.where((p) => p.id != post.id).toList(),
    );
    if (created == null) return;
    showToast(
      post.comm == null
          ? 'Posted for people nearby'
          : 'Posted in the community',
    );
    await sync();
  }

  Future<bool> deletePost(String postId) async {
    if (postId.startsWith('u')) {
      showToast('Wait for the post to finish publishing');
      return false;
    }
    final done = await _change(() async {
      await _api.deletePost(postId);
      return null;
    }, failed: 'Post not deleted.');
    if (done == null) return false;
    state = state.copyWith(
      userPosts: state.userPosts.where((p) => p.id != postId).toList(),
    );
    unawaited(_save());
    showToast('Post deleted');
    return true;
  }

  Future<Map<String, dynamic>?> fetchUserProfile(String personId) async {
    try {
      if (!_signedIn) return null;
      final data = await _api.getUser(personId);
      if (data['person'] is Map<String, dynamic>) _people([data['person']]);
      return data;
    } catch (_) {
      return null;
    }
  }

  Future<void> refreshFeed() async {
    HapticFeedback.lightImpact();
    state = state.copyWith(isRefreshingFeed: true);
    final ok = await _reloadFeed();
    if (_disposed) return;
    state = state.copyWith(isRefreshingFeed: false);
    if (_signedIn && !ok) {
      showToast('Could not refresh. Check your connection.');
    }
  }

  Future<void> toggleJoinCommunity(String commId) async {
    final joining = !(state.joined[commId] ?? false);
    state = state.copyWith(joined: _withFlag(state.joined, commId, joining));
    final result = await _change(
      () => _api.toggleJoinCommunity(commId),
      failed: joining ? 'Not joined.' : 'Not left.',
    );
    if (_disposed || !_signedIn) return;
    final actual = result == null ? !joining : result['joined'] == true;
    state = state.copyWith(joined: _withFlag(state.joined, commId, actual));
    if (result != null && actual) {
      final c = state.communities.where((e) => e.id == commId).firstOrNull;
      if (c != null) showToast('Joined ${c.name}');
    }
    unawaited(_save());
    // Its posts now join or leave the feed.
    if (result != null) unawaited(_reloadFeed());
  }

  /// Returns the new community, or null when it was not created.
  Future<Community?> createCommunity({
    required String name,
    required String about,
    required String when,
  }) async {
    final result = await _change(
      () => _api.createCommunity(
        name: name.trim(),
        about: about.trim(),
        when: when.trim(),
      ),
      failed: 'Not created.',
    );
    final raw = result?['community'];
    if (raw is! Map<String, dynamic>) return null;
    final community = Community.fromJson(raw);
    state = state.copyWith(
      communities: [
        community,
        ...state.communities.where((c) => c.id != community.id),
      ],
      joined: {...state.joined, community.id: true},
    );
    showToast('${community.name} is live');
    return community;
  }

  Future<bool> deleteCommunity(String commId) async {
    final done = await _change(() async {
      await _api.deleteCommunity(commId);
      return null;
    }, failed: 'Community not deleted.');
    if (done == null) return false;
    state = state.copyWith(
      communities: state.communities.where((c) => c.id != commId).toList(),
      joined: _withFlag(state.joined, commId, false),
    );
    showToast('Community deleted');
    unawaited(_reloadFeed());
    return true;
  }

  /// The people in a community who can be shown. Null when it did not load.
  Future<List<Person>?> fetchCommunityPeople(String commId) async {
    final data = await _change(
      () => _api.getCommunity(commId),
      failed: 'Could not load members.',
    );
    return data == null ? null : _people(data['people']);
  }

  Future<bool> sendCoffeeRequest(
    String personId,
    String kind,
    DateTime at, {
    String place = '',
    String note = '',
  }) async {
    final p = personById(personId);
    if (p == null) return false;
    final cleanNote = note.trim();
    final cleanPlace = place.trim();
    final slot = formatSlot(at);
    final result = await _change(
      () => _api.sendRequest(
        toUserId: personId,
        kind: kind,
        slot: slot,
        at: at,
        place: cleanPlace,
        note: cleanNote,
      ),
      failed: 'Request not sent.',
    );
    if (result == null) return false;
    state = state.copyWith(
      sent: {...state.sent, personId: kind},
      outNotes: {
        ...state.outNotes,
        personId: [kind, slot, cleanNote, cleanPlace],
      },
      selectedKind: kind,
    );
    unawaited(_save());
    showToast('${kindById(kind).label} request sent to ${p.firstName}');
    return true;
  }

  Future<bool> withdrawRequest(String personId) async {
    final done = await _change(() async {
      await _api.withdrawRequest(personId);
      return null;
    }, failed: 'Not taken back.');
    if (done == null) {
      // They may have accepted it just now.
      unawaited(sync());
      return false;
    }
    state = state.copyWith(
      sent: {...state.sent}..remove(personId),
      outNotes: {...state.outNotes}..remove(personId),
    );
    unawaited(_save());
    showToast('Request taken back');
    return true;
  }

  Future<bool> acceptIncomingRequest(String personId) async {
    final result = await _change(
      () => _api.acceptRequest(personId),
      failed: 'Not accepted.',
    );
    if (result == null) {
      // It may have been taken back.
      unawaited(sync());
      return false;
    }
    HapticFeedback.mediumImpact();
    final note = state.inNotes[personId] ?? const ['coffee', ''];
    final raw = result['plan'];
    final plan = raw is Map<String, dynamic>
        ? MeetPlan.fromJson(raw)
        : MeetPlan(kind: note[0], slot: note[1]);
    state = state.copyWith(
      inReq: {...state.inReq, personId: 'ok'},
      accepted: {...state.accepted, personId: true},
      matchWith: personId,
      plans: {...state.plans, personId: plan},
    );
    unawaited(_save());
    return true;
  }

  Future<void> declineIncomingRequest(String personId) async {
    final result = await _change(
      () => _api.declineRequest(personId),
      failed: 'Not declined.',
    );
    if (result == null) return;
    state = state.copyWith(inReq: {...state.inReq, personId: 'no'});
    unawaited(_save());
    showToast('Declined quietly. They will not be told.');
  }

  void _setPlan(String personId, MeetPlan plan) {
    state = state.copyWith(plans: {...state.plans, personId: plan});
    unawaited(_save());
  }

  Future<bool> changePlan(String personId, DateTime at, String place) async {
    final slot = formatSlot(at);
    final cleanPlace = place.trim();
    final result = await _change(
      () => _api.changePlan(personId, slot: slot, at: at, place: cleanPlace),
      failed: 'Plan not changed.',
    );
    if (result == null) return false;
    _setPlan(
      personId,
      (state.plans[personId] ?? const MeetPlan()).copyWith(
        slot: slot,
        at: at,
        place: cleanPlace,
      ),
    );
    showToast('Plan updated to $slot');
    return true;
  }

  Future<bool> cancelPlan(String personId) async {
    final done = await _change(() async {
      await _api.cancelPlan(personId);
      return null;
    }, failed: 'Plan not cancelled.');
    if (done == null) return false;
    _setPlan(
      personId,
      (state.plans[personId] ?? const MeetPlan()).copyWith(status: 'cancelled'),
    );
    showToast('Plan cancelled. Your chat stays open.');
    return true;
  }

  /// Closes a past plan. Only real meetups count as a coffee.
  Future<bool> answerMet(String personId, bool met) async {
    final done = await _change(() async {
      await _api.answerMet(personId, met);
      return null;
    }, failed: 'Answer not saved.');
    if (done == null) return false;
    _setPlan(
      personId,
      (state.plans[personId] ?? const MeetPlan()).copyWith(status: 'done'),
    );
    showToast(met ? 'Nice! One more coffee met.' : 'Thanks for telling us');
    unawaited(sync());
    return true;
  }

  void openChat(String personId) {
    _chatPollTimer?.cancel();
    state = state.copyWith(
      activeChatPersonId: personId,
      unread: {...state.unread}..remove(personId),
    );
    unawaited(_save());
    unawaited(_loadChat(personId));
    _chatPollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (state.activeChatPersonId == personId) {
        unawaited(_loadChat(personId));
      }
    });
  }

  void _onLiveEvent(String event, Map<String, dynamic> data) {
    if (_disposed || !_signedIn) return;
    final personId = data['personId'];
    if (personId is! String) return;
    if (event == 'message:new') {
      final raw = data['message'];
      if (raw is Map) {
        _onLiveMessage(
          personId,
          ChatMessage.fromJson(Map<String, dynamic>.from(raw)),
        );
      }
      return;
    }
    if (event == 'request:withdrawn') {
      unawaited(sync());
      return;
    }
    final name = personById(personId)?.firstName ?? 'Someone';
    final (title, body) = switch (event) {
      'plan:rescheduled' => (
        '$name changed your meetup',
        [
          '${data['slot'] ?? ''}',
          '${data['place'] ?? ''}',
        ].where((t) => t.isNotEmpty).join(' · '),
      ),
      'plan:cancelled' => (
        '$name cancelled your meetup',
        '${data['slot'] ?? 'It'} is off. Your chat stays open.',
      ),
      _ => ('${data['title'] ?? 'BrewNear'}', '${data['body'] ?? ''}'),
    };
    unawaited(
      sync().then((_) {
        if (_disposed || !_signedIn) return;
        showNotification(
          AppNotificationData(
            personId: personId,
            title: title,
            body: body,
            onTap: () => _openFor(event, personId),
          ),
        );
      }),
    );
  }

  void _openFor(String type, String personId) {
    if (type == 'request:received' || type == 'request_received') {
      onSessionEnded?.call(); // Back to the main tabs.
      setReqTab('in');
      setTab(2);
    } else {
      onOpenChatFromNotif?.call(personId);
    }
  }

  void _onPushOpened(String type, String personId) {
    if (_disposed || personId.isEmpty) return;
    _openWhenReady(() => _openFor(type, personId));
  }

  /// Runs [open] after fresh data is there, or as soon as it can be loaded.
  void _openWhenReady(VoidCallback open) {
    _afterSync = open;
    final running = _activeSync;
    unawaited(
      running == null
          ? sync()
          : running.then((_) => _afterSync == null ? true : sync()),
    );
  }

  /// Opens a shared link such as brewnear://posts/abc or brewnear://u/abc.
  void openLink(Uri uri) {
    final id = uri.pathSegments.firstOrNull;
    if (uri.scheme != 'brewnear' || id == null || id.isEmpty) return;
    Future<void> open() async {
      if (uri.host == 'posts') {
        var post = state.userPosts.where((p) => p.id == id).firstOrNull;
        if (post == null) {
          try {
            final data = await _api.getPost(id);
            if (_disposed) return;
            post = _readPosts([data['post']]).firstOrNull;
          } catch (_) {
            if (_disposed) return;
          }
        }
        if (post == null) {
          showToast('This post is not available');
        } else {
          onOpenPostFromLink?.call(post);
        }
      } else if (uri.host == 'u' && id != state.me.id) {
        final data = await fetchUserProfile(id);
        if (_disposed) return;
        final person = data?['person'];
        if (person is Map<String, dynamic>) {
          onOpenPersonFromLink?.call(Person.fromJson(person));
        } else {
          showToast('This profile is not available');
        }
      }
    }

    // The sign-in may still be loading; it runs this once data has arrived.
    _afterSync = () => unawaited(open());
    if (_signedIn) _openWhenReady(_afterSync!);
  }

  void _onLiveMessage(String personId, ChatMessage message) {
    final active = state.activeChatPersonId == personId;
    state = state.copyWith(
      chat: {
        ...state.chat,
        personId: [...(state.chat[personId] ?? const []), message],
      },
      unread: active ? null : {...state.unread, personId: true},
    );
    unawaited(_save());
    if (active) {
      unawaited(_loadChat(personId));
    } else {
      showNotification(
        AppNotificationData(
          personId: personId,
          title: personById(personId)?.name ?? 'New message',
          body: message.x,
          onTap: () => _openFor('message:new', personId),
        ),
      );
    }
  }

  Future<void> _loadChat(String personId) async {
    if (!_signedIn) return;
    final session = _session;
    try {
      final res = await _api.getMessages(personId);
      if (_disposed || session != _session) return;
      final msgs = (res['messages'] as List? ?? const [])
          .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
          .toList();
      // Messages that did not go out yet stay visible below the others.
      final unsent = (state.chat[personId] ?? const <ChatMessage>[]).where(
        (m) => m.status != MessageStatus.sent,
      );
      state = state.copyWith(
        chat: {
          ...state.chat,
          personId: [...msgs, ...unsent],
        },
        online: _withFlag(state.online, personId, res['online'] == true),
      );
      unawaited(_save());
    } catch (_) {
      // The next poll tries again.
    }
  }

  void closeChat() {
    _chatPollTimer?.cancel();
    if (_disposed) return;
    state = state.copyWith(activeChatPersonId: null);
  }

  Future<void> sendChatMessage(String personId, String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    HapticFeedback.selectionClick();
    final message = ChatMessage(
      f: 'me',
      x: clean,
      t: '',
      ts: DateTime.now().millisecondsSinceEpoch,
      status: MessageStatus.sending,
    );
    _replaceMessage(personId, null, message);
    final result = await _change(
      () => _api.sendMessage(personId, clean),
      failed: 'Message not sent.',
    );
    if (_disposed || !_signedIn) return;
    _replaceMessage(
      personId,
      message,
      message.withStatus(
        result == null ? MessageStatus.failed : MessageStatus.sent,
      ),
    );
    if (result != null) await _loadChat(personId);
  }

  Future<void> retryChatMessage(String personId, ChatMessage message) async {
    if (message.status != MessageStatus.failed) return;
    _replaceMessage(personId, message, null);
    await sendChatMessage(personId, message.x);
  }

  void _replaceMessage(String personId, ChatMessage? old, ChatMessage? next) {
    final messages = [...(state.chat[personId] ?? const <ChatMessage>[])];
    final index = old == null
        ? -1
        : messages.indexWhere((m) => m.ts == old.ts && m.status == old.status);
    if (index >= 0) messages.removeAt(index);
    if (next != null) {
      messages.insert(index >= 0 ? index : messages.length, next);
    }
    state = state.copyWith(chat: {...state.chat, personId: messages});
    unawaited(_save());
  }

  Future<void> toggleVisibleOnRadar() async {
    final next = !state.visibleOnRadar;
    if (await _updateMe({'visibleOnRadar': next}, failed: 'Not changed.')) {
      showToast(
        next ? 'You are visible on the radar' : 'You are hidden from the radar',
      );
    }
  }

  Future<void> toggleSocShowOnlyAfterCoffee() async {
    await _updateMe({
      'socShowOnlyAfterCoffee': !state.socShowOnlyAfterCoffee,
    }, failed: 'Not changed.');
  }

  Future<void> toggleOpenForCoffee() async {
    await _updateMe({
      'openForCoffee': !state.me.openForCoffee,
    }, failed: 'Not changed.');
  }

  Future<bool> submitReport({
    required String reason,
    required String details,
    String? targetId,
    String? postId,
    String? commentId,
    String? communityId,
  }) async {
    final result = await _change(
      () => _api.submitReport(
        reason: reason,
        details: details.trim(),
        targetId: targetId,
        postId: postId,
        commentId: commentId,
        communityId: communityId,
      ),
      failed: 'Report not sent.',
    );
    if (result == null) return false;
    showToast('Report sent. Thank you!');
    return true;
  }

  Future<void> loadBlocked() async {
    final result = await _change(
      _api.getBlocks,
      failed: 'Could not load blocked people.',
    );
    if (result == null) return;
    state = state.copyWith(
      blocked: (result['blocked'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(
            (b) => BlockedPerson(
              b['id'] as String,
              b['name'] as String? ?? '',
              b['role'] as String? ?? '',
            ),
          )
          .toList(),
    );
  }

  Future<bool> blockPerson(String personId) async {
    final done = await _change(() async {
      await _api.blockUser(personId);
      return null;
    }, failed: 'Not blocked.');
    if (done == null) return false;
    state = state.copyWith(
      nearbyPeople: state.nearbyPeople.where((p) => p.id != personId).toList(),
      userPosts: state.userPosts.where((p) => p.pid != personId).toList(),
      inReq: {...state.inReq}..remove(personId),
      sent: {...state.sent}..remove(personId),
      accepted: {...state.accepted}..remove(personId),
      plans: {...state.plans}..remove(personId),
      chat: {...state.chat}..remove(personId),
      unread: {...state.unread}..remove(personId),
    );
    unawaited(_save());
    unawaited(loadBlocked());
    showToast('Blocked. You will not see each other.');
    return true;
  }

  Future<void> unblockPerson(String personId) async {
    final done = await _change(() async {
      await _api.unblockUser(personId);
      return null;
    }, failed: 'Not unblocked.');
    if (done == null) return;
    state = state.copyWith(
      blocked: state.blocked.where((b) => b.id != personId).toList(),
    );
    showToast('Unblocked');
    unawaited(sync());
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
    if (_disposed) return;
    _toastTimer?.cancel();
    state = state.copyWith(currentToast: message);
    _toastTimer = Timer(const Duration(milliseconds: 2800), () {
      if (_disposed) return;
      state = state.copyWith(currentToast: null);
    });
  }

  Future<void> _signOutTo(AppRoute route) async {
    final request = _api
        .signOut(pushToken: _push.token)
        .timeout(const Duration(seconds: 5));
    try {
      await request;
    } catch (_) {
      // Signing out on this phone must work without a connection too.
    }
    await _endSession();
    if (_disposed) return;
    state = _freshState(route);
  }

  Future<void> signOut() async {
    await _signOutTo(AppRoute.onboard);
    showToast('Signed out');
  }

  Future<void> resetAll() => _signOutTo(AppRoute.splash);

  /// Returns null when the account is gone, otherwise what went wrong.
  Future<String?> deleteAccount(String password) async {
    try {
      await _api.deleteAccount(password);
    } catch (error) {
      return _reason(error);
    }
    await _endSession();
    if (_disposed) return null;
    onSessionEnded?.call();
    state = _freshState(AppRoute.onboard);
    showToast('Your account is deleted');
    return null;
  }
}

/// Replaced in tests to answer without a server.
final apiClientProvider = Provider<ApiClient>((_) => ApiClient());

final appProvider = NotifierProvider<AppNotifier, AppState>(AppNotifier.new);
