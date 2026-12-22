import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/api_client.dart';

enum AppRoute { splash, onboard, setup, main }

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
  final List<Person> nearbyPeople;
  final bool isScanningNearby;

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
    this.nearbyPeople = kPeople,
    this.isScanningNearby = false,
    this.reqTab = 'in',
    this.selectedKind = 'coffee',
    this.selectedSlot = 'Today 6:00 PM',
    this.sent = const {},
    this.outNotes = const {},
    this.inReq = const {'p3': 'wait', 'p6': 'wait'},
    this.inNotes = const {},
    this.accepted = const {'p4': true},
    this.plans = const {
      'p4': ['coffee', 'Today 6:00 PM'],
    },
    this.matchWith = 'p3',
    this.matchKind = const ['chai', 'Today 4:30 PM'],
    this.userPosts = const [],
    this.liked = const {},
    this.comments = const {},
    this.joined = const {'c2': true},
    Map<String, List<ChatMessage>>? chat,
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
  })  : me = me ?? UserProfile(),
        chat = chat ?? defaultChat;

  static const Map<String, List<ChatMessage>> defaultChat = {
    'p4': [
      ChatMessage(
        f: 'them',
        x: 'Hey Kartik! Saw you are in Vista Tower too. Loved your post on hiring.',
        t: '5:12 PM',
      ),
      ChatMessage(
        f: 'me',
        x: 'Thank you! Would love to hear how Pixelmint hires designers.',
        t: '5:14 PM',
      ),
      ChatMessage(
        f: 'them',
        x: 'Happy to. Ground floor café at 6?',
        t: '5:15 PM',
      ),
    ],
  };

  int get pendingReceivedCount => inReq.values.where((v) => v == 'wait').length;
  int get unreadChatsCount => unread.length;
  List<PostItem> get allPosts => [...userPosts, ...kSamplePosts];
  String get activeLocationName =>
      (currentLocationName != null && currentLocationName!.isNotEmpty)
          ? currentLocationName!
          : kBuildings[me.buildingIndex].name;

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
    List<Person>? nearbyPeople,
    bool? isScanningNearby,
    String? reqTab,
    String? selectedKind,
    String? selectedSlot,
    Map<String, String>? sent,
    Map<String, List<String>>? outNotes,
    Map<String, String>? inReq,
    Map<String, List<String>>? inNotes,
    Map<String, bool>? accepted,
    Map<String, List<String>>? plans,
    String? matchWith,
    List<String>? matchKind,
    List<PostItem>? userPosts,
    Map<String, bool>? liked,
    Map<String, List<CommentItem>>? comments,
    Map<String, bool>? joined,
    Map<String, List<ChatMessage>>? chat,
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
      nearbyPeople: nearbyPeople ?? this.nearbyPeople,
      isScanningNearby: isScanningNearby ?? this.isScanningNearby,
      reqTab: reqTab ?? this.reqTab,
      selectedKind: selectedKind ?? this.selectedKind,
      selectedSlot: selectedSlot ?? this.selectedSlot,
      sent: sent ?? this.sent,
      outNotes: outNotes ?? this.outNotes,
      inReq: inReq ?? this.inReq,
      inNotes: inNotes ?? this.inNotes,
      accepted: accepted ?? this.accepted,
      plans: plans ?? this.plans,
      matchWith: matchWith ?? this.matchWith,
      matchKind: matchKind ?? this.matchKind,
      userPosts: userPosts ?? this.userPosts,
      liked: liked ?? this.liked,
      comments: comments ?? this.comments,
      joined: joined ?? this.joined,
      chat: chat ?? this.chat,
      unread: unread ?? this.unread,
      activeChatPersonId: identical(activeChatPersonId, _unset)
          ? this.activeChatPersonId
          : activeChatPersonId as String?,
      isTyping: isTyping ?? this.isTyping,
      visibleOnRadar: visibleOnRadar ?? this.visibleOnRadar,
      socShowOnlyAfterCoffee: socShowOnlyAfterCoffee ?? this.socShowOnlyAfterCoffee,
      currentLocationName: identical(currentLocationName, _unset)
          ? this.currentLocationName
          : currentLocationName as String?,
      latitude: identical(latitude, _unset) ? this.latitude : latitude as double?,
      longitude: identical(longitude, _unset) ? this.longitude : longitude as double?,
      locationPromptedThisSession: locationPromptedThisSession ?? this.locationPromptedThisSession,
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
  static const String _permAskedKey = 'brewnear-loc-perm-asked';
  static const String _tokenKey = 'brewnear-auth-token';

  Timer? _notifTimer;
  Timer? _toastTimer;
  Timer? _incomingTimer;
  final Random _rng = Random();
  final ApiClient _api = ApiClient();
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
      _incomingTimer?.cancel();
    });
    Future.microtask(init);
    return AppState();
  }

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_disposed) return;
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
          socShowOnlyAfterCoffee: data['socShow'] as bool?,
          sent: data['sent'] is Map ? Map<String, String>.from(data['sent'] as Map) : null,
          outNotes: data['outNotes'] is Map
              ? (data['outNotes'] as Map).map(
                  (k, v) => MapEntry(k as String, List<String>.from(v as List)),
                )
              : null,
          inReq: data['inReq'] is Map ? Map<String, String>.from(data['inReq'] as Map) : null,
          inNotes: data['inNotes'] is Map
              ? (data['inNotes'] as Map).map(
                  (k, v) => MapEntry(k as String, List<String>.from(v as List)),
                )
              : null,
          accepted: data['accepted'] is Map ? Map<String, bool>.from(data['accepted'] as Map) : null,
          liked: data['liked'] is Map ? Map<String, bool>.from(data['liked'] as Map) : null,
          joined: data['joined'] is Map ? Map<String, bool>.from(data['joined'] as Map) : null,
          unread: data['unread'] is Map ? Map<String, bool>.from(data['unread'] as Map) : null,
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
                    (v as List).map((e) => CommentItem.fromJson(e as Map<String, dynamic>)).toList(),
                  ),
                )
              : null,
          chat: data['chat'] is Map
              ? (data['chat'] as Map).map(
                  (k, v) => MapEntry(
                    k as String,
                    (v as List).map((e) => ChatMessage.fromJson(e as Map<String, dynamic>)).toList(),
                  ),
                )
              : null,
        );
      }
    } catch (_) {
      // Ignore corrupted state and use defaults
    }
    unawaited(_requestPermissionsOnFirstLaunch());
    unawaited(_syncFromBackend());
  }

  Future<void> _syncFromBackend() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString(_tokenKey);
      if (savedToken != null && savedToken.isNotEmpty) {
        _api.token = savedToken;
      } else {
        final loginData = await _api.demoLogin();
        final token = loginData['token'] as String?;
        if (token != null && token.isNotEmpty) {
          await prefs.setString(_tokenKey, token);
        }
      }
      if (_disposed) return;
      _backendOnline = true;

      final results = await Future.wait([
        _api.getMe(),
        _api.getRequests(),
        _api.getUpcomingPlans(),
        _api.getPosts(),
        _api.getCommunities(),
      ]);
      if (_disposed) return;

      final meData = results[0];
      final reqData = results[1];
      final plansData = results[2];
      final postsData = results[3];
      final commData = results[4];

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
      for (final p in (plansData['plans'] as List? ?? const [])) {
        final m = p as Map<String, dynamic>;
        final pid = m['personId'] as String;
        nextAccepted[pid] = true;
        nextPlans[pid] = [
          m['kind'] as String? ?? 'coffee',
          m['slot'] as String? ?? 'Today 6:00 PM',
        ];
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

      // Separate non-sample posts into userPosts so allPosts doesn't duplicate kSamplePosts
      final sampleIds = kSamplePosts.map((e) => e.id).toSet();
      final customPosts = backendPosts.where((p) => !sampleIds.contains(p.id)).toList();

      state = state.copyWith(
        me: nextMe,
        inReq: nextInReq.isNotEmpty ? nextInReq : state.inReq,
        inNotes: nextInNotes.isNotEmpty ? nextInNotes : state.inNotes,
        sent: nextSent,
        outNotes: nextOutNotes,
        accepted: nextAccepted.isNotEmpty ? nextAccepted : state.accepted,
        plans: nextPlans.isNotEmpty ? nextPlans : state.plans,
        userPosts: customPosts,
        liked: {...state.liked, ...nextLiked},
        joined: nextJoined.isNotEmpty ? nextJoined : state.joined,
      );
      _save();
    } catch (_) {
      _backendOnline = false;
    }
  }

  Future<void> _requestPermissionsOnFirstLaunch() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_disposed) return;
      final alreadyAsked = prefs.getBool(_permAskedKey) ?? false;
      if (alreadyAsked) return;

      await prefs.setBool(_permAskedKey, true);

      // 1. Location permission
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (_disposed) return;
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        await fetchAndUseCurrentLocation();
      }

      // 2. Gallery / Photos & Videos permission
      if (_disposed) return;
      final photoStatus = await Permission.photos.request();
      if (photoStatus.isDenied && !_disposed) {
        await Permission.storage.request();
      }
      if (!_disposed) {
        await Permission.videos.request();
      }
    } catch (_) {
      // Ignore on platforms/tests without plugin implementations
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
        'cmts': state.comments.map((k, v) => MapEntry(k, v.map((c) => c.toJson()).toList())),
        'chat': state.chat.map((k, v) => MapEntry(k, v.map((m) => m.toJson()).toList())),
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
      _scheduleIncomingRequest();
    } else {
      state = state.copyWith(route: AppRoute.onboard);
    }
  }

  void _scheduleIncomingRequest() {
    if (state.gotIn || _incomingTimer != null) return;
    _incomingTimer = Timer(const Duration(seconds: 16), () {
      if (_disposed || state.gotIn) return;
      final nextInReq = {...state.inReq, 'p0': 'wait'};
      final nextInNotes = {
        ...state.inNotes,
        'p0': [
          'coffee',
          'Today 5:30 PM',
          'Hey! Saw your post about hiring. Coffee at the ground floor café?',
        ],
      };
      state = state.copyWith(
        gotIn: true,
        inReq: nextInReq,
        inNotes: nextInNotes,
      );
      _save();
      showNotification(
        AppNotificationData(
          personId: 'p0',
          title: 'Riya Malhotra wants a coffee',
          body: 'Today 5:30 PM · Ground floor café',
          onTap: () {
            state = state.copyWith(
              reqTab: 'in',
              mainTab: 2,
              route: AppRoute.main,
            );
            onOpenRequestsFromNotif?.call();
          },
        ),
      );
    });
  }

  void setTab(int idx) {
    HapticFeedback.selectionClick();
    state = state.copyWith(mainTab: idx);
    if (idx == 1) {
      unawaited(scanNearby());
    }
  }

  Future<void> scanNearby({String? role}) async {
    if (state.isScanningNearby) return;
    final activeRole = role ?? state.roleFilter;
    state = state.copyWith(isScanningNearby: true);

    List<Person>? fetched;
    final scanDelay = Future<void>.delayed(const Duration(milliseconds: 950));
    try {
      if (!_backendOnline) {
        await _api.demoLogin();
        _backendOnline = true;
      }
      final res = await _api.getNearby(
        role: activeRole,
        lat: state.latitude,
        lng: state.longitude,
      );
      final rawList = res['people'] as List? ?? const [];
      fetched = rawList
          .whereType<Map<String, dynamic>>()
          .map(Person.fromJson)
          .toList();
    } catch (_) {
      // Keep local kPeople fallback when offline
    }

    await scanDelay;
    if (_disposed) return;
    state = state.copyWith(
      isScanningNearby: false,
      nearbyPeople: fetched ?? state.nearbyPeople,
    );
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
      unawaited(_api.updateMe({
        'name': nextMe.name,
        'role': nextMe.role,
        'co': nextMe.co,
        'bio': nextMe.bio,
      }).catchError((_) => <String, dynamic>{}));
    }
  }

  void updateProfilePhoto(String path) {
    state = state.copyWith(me: state.me.copyWith(photoPath: path));
    _save();
    showToast('Photo updated');
    if (_backendOnline) {
      unawaited(_api.uploadProfilePhoto(path).then((url) {
        if (url != null && !_disposed) {
          state = state.copyWith(me: state.me.copyWith(photoPath: url));
          _save();
        }
      }).catchError((_) {}));
    }
  }

  void setBuilding(int idx) {
    state = state.copyWith(
      me: state.me.copyWith(buildingIndex: idx),
      currentLocationName: null,
    );
    _save();
    if (_backendOnline) {
      unawaited(_api.updateLocation(
        buildingIndex: idx,
        currentLocationName: null,
      ).catchError((_) => <String, dynamic>{}));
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
    showToast('Location set to $name');
    if (_backendOnline) {
      unawaited(_api.updateLocation(
        latitude: lat,
        longitude: lng,
        currentLocationName: name,
      ).catchError((_) => <String, dynamic>{}));
    }
  }

  Future<List<Map<String, dynamic>>> fetchNearbyPlaces() async {
    try {
      double? lat = state.latitude;
      double? lng = state.longitude;
      if (lat == null || lng == null) {
        final perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.whileInUse || perm == LocationPermission.always) {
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
      if (!_backendOnline) {
        await _api.demoLogin();
        _backendOnline = true;
      }
      final res = await _api.getNearbyPlaces(lat: lat, lng: lng);
      return (res['places'] as List? ?? const []).whereType<Map<String, dynamic>>().toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<Map<String, dynamic>>> searchRealPlaces(String query) async {
    try {
      if (query.trim().length < 2) return const [];
      if (!_backendOnline) {
        await _api.demoLogin();
        _backendOnline = true;
      }
      final res = await _api.searchPlaces(query);
      return (res['places'] as List? ?? const []).whereType<Map<String, dynamic>>().toList();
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

      String label = '${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}';
      try {
        final placemarks = await Geocoding().placemarkFromCoordinates(pos.latitude, pos.longitude);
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
      unawaited(_api.updateMe({
        'linkedin': li.trim(),
        'instagram': ig.trim(),
        'youtube': yt.trim(),
        'facebook': fb.trim(),
      }).catchError((_) => <String, dynamic>{}));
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
      _scheduleIncomingRequest();
    }
    _save();
  }

  void setRoleFilter(String role) {
    state = state.copyWith(roleFilter: role);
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

  void addComment(String postId, String text) {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final list = [...(state.comments[postId] ?? <CommentItem>[])];
    list.add(CommentItem(x: clean, ts: DateTime.now().millisecondsSinceEpoch));
    state = state.copyWith(comments: {...state.comments, postId: list});
    _save();
    if (_backendOnline) {
      unawaited(_api.addComment(postId, clean).catchError((_) => <String, dynamic>{}));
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
      pid: 'me',
      ts: DateTime.now().millisecondsSinceEpoch,
      text: text.trim(),
      imgPath: imgPath,
      media: media,
      comm: (commId != null && commId.isNotEmpty) ? commId : null,
    );
    state = state.copyWith(userPosts: [post, ...state.userPosts]);
    _save();
    showToast('Posted for people nearby');
    if (_backendOnline) {
      unawaited(_uploadAndCreatePost(post));
    }
  }

  Future<void> _uploadAndCreatePost(PostItem post) async {
    try {
      final uploadedMedia = <Map<String, dynamic>>[];
      String? uploadedImgPath = post.imgPath;
      for (final m in post.media) {
        if (m.filePath != null && m.filePath!.isNotEmpty && !m.filePath!.startsWith('/uploads/')) {
          final res = await _api.uploadMedia(m.filePath!);
          final url = res['filePath'] as String?;
          if (url != null) {
            if (m.type == PostMediaType.image && uploadedImgPath == m.filePath) {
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
    } catch (_) {}
  }

  Future<Map<String, dynamic>?> fetchUserProfile(String personId) async {
    try {
      if (!_backendOnline) {
        await _api.demoLogin();
        _backendOnline = true;
      }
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
    await Future.delayed(const Duration(milliseconds: 900));
    if (_disposed) return;
    final fresh = !state.refreshed;
    if (fresh) {
      final post = PostItem(
        id: 'r1',
        pid: 'p6',
        ts: DateTime.now().millisecondsSinceEpoch - 60000,
        text: 'We are hiring 3 product designers at Talentra, 2 minutes from Vista Business Tower. Happy to chat over coffee if you or a friend are looking.',
        likes: 12,
        cm: 3,
      );
      state = state.copyWith(
        refreshed: true,
        isRefreshingFeed: false,
        userPosts: [post, ...state.userPosts],
      );
      _save();
    } else {
      state = state.copyWith(isRefreshingFeed: false);
    }
    showToast(fresh ? 'New posts nearby' : 'You are up to date');
  }

  void toggleJoinCommunity(String commId) {
    final next = {...state.joined};
    if (next[commId] == true) {
      next.remove(commId);
    } else {
      next[commId] = true;
      final c = kCommunities.firstWhere((e) => e.id == commId);
      showToast('Joined ${c.name}');
    }
    state = state.copyWith(joined: next);
    _save();
    if (_backendOnline) {
      unawaited(_api.toggleJoinCommunity(commId).catchError((_) => <String, dynamic>{}));
    }
  }

  void sendCoffeeRequest(String personId, String kind, String slot, {String note = ''}) {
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
      unawaited(_api.sendRequest(
        toUserId: personId,
        kind: kind,
        slot: slot,
        note: cleanNote,
      ).catchError((_) => <String, dynamic>{}));
    }

    final delayMs = 4200 + _rng.nextInt(2500);
    Future.delayed(Duration(milliseconds: delayMs), () {
      if (_disposed || state.accepted[personId] == true) return;
      final nextChat = {...state.chat};
      if (!nextChat.containsKey(personId)) {
        final initialMsgs = <ChatMessage>[];
        if (cleanNote.isNotEmpty) {
          initialMsgs.add(ChatMessage(f: 'me', x: cleanNote, t: nowTimeFormatted()));
        }
        initialMsgs.add(
          ChatMessage(
            f: 'them',
            x: 'Hi ${state.me.firstName}! $slot works for me. See you there.',
            t: nowTimeFormatted(),
          ),
        );
        nextChat[personId] = initialMsgs;
      }
      state = state.copyWith(
        accepted: {...state.accepted, personId: true},
        matchWith: personId,
        matchKind: [kind, slot],
        plans: {
          ...state.plans,
          personId: [kind, slot],
        },
        unread: {...state.unread, personId: true},
        chat: nextChat,
      );
      _save();
      showNotification(
        AppNotificationData(
          personId: personId,
          title: '${p.firstName} said yes to your ${kindById(kind).label.toLowerCase()}',
          body: '$slot · tap to see the plan',
          onTap: () => onOpenMatchFromNotif?.call(personId),
        ),
      );
    });
  }

  void acceptIncomingRequest(String personId) {
    final note = state.inNotes[personId] ??
        (personId == 'p3' ? ['chai', 'Today 4:30 PM'] : ['coffee', 'Tomorrow 11 AM']);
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
      unawaited(_api.acceptRequest(personId).catchError((_) => <String, dynamic>{}));
    }
  }

  void declineIncomingRequest(String personId) {
    state = state.copyWith(inReq: {...state.inReq, personId: 'no'});
    _save();
    showToast('Declined quietly. They will not be told.');
    if (_backendOnline) {
      unawaited(_api.declineRequest(personId).catchError((_) => <String, dynamic>{}));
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
      unawaited(_api.reschedulePlan(personId, slot).catchError((_) => <String, dynamic>{}));
    }
  }

  void openChat(String personId) {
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
      unawaited(_api.getMessages(personId).then((res) {
        if (_disposed) return;
        final msgs = (res['messages'] as List? ?? const [])
            .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
            .toList();
        if (msgs.isNotEmpty) {
          state = state.copyWith(chat: {...state.chat, personId: msgs});
          _save();
        }
      }).catchError((_) {}));
    }
  }

  void closeChat() {
    state = state.copyWith(activeChatPersonId: null);
  }

  static final List<MapEntry<RegExp, String>> _replyRules = [
    MapEntry(RegExp(r'late|der', caseSensitive: false), 'No worries, take your time!'),
    MapEntry(RegExp(r'caf|where|kaha', caseSensitive: false), 'Ground floor café, the one next to the lifts.'),
    MapEntry(RegExp(r'way|aa raha|coming', caseSensitive: false), 'Great, grabbing a window table.'),
    MapEntry(RegExp(r'see you|milte', caseSensitive: false), 'See you! ☕'),
    MapEntry(RegExp(r'thank', caseSensitive: false), 'Anytime!'),
  ];

  static const List<String> _fallbackReplies = [
    'Haha, perfect.',
    'Sounds good! I will grab a window table.',
    'Sure, bring your laptop, would love to see it.',
    'See you there!',
  ];

  void sendChatMessage(String personId, String text) {
    final clean = text.trim();
    if (clean.isEmpty) return;
    HapticFeedback.selectionClick();
    final currentMsgs = [...(state.chat[personId] ?? <ChatMessage>[])];
    currentMsgs.add(ChatMessage(f: 'me', x: clean, t: nowTimeFormatted()));
    state = state.copyWith(
      chat: {...state.chat, personId: currentMsgs},
      isTyping: true,
    );
    if (_backendOnline) {
      unawaited(_api.sendMessage(personId, clean).catchError((_) => <String, dynamic>{}));
    }

    String reply = _fallbackReplies[currentMsgs.length % _fallbackReplies.length];
    for (final rule in _replyRules) {
      if (rule.key.hasMatch(clean)) {
        reply = rule.value;
        break;
      }
    }

    final delayMs = 1400 + _rng.nextInt(1200);
    Future.delayed(Duration(milliseconds: delayMs), () {
      if (_disposed) return;
      final msgs = [...(state.chat[personId] ?? <ChatMessage>[])];
      msgs.add(ChatMessage(f: 'them', x: reply, t: nowTimeFormatted()));
      final isElsewhere = state.activeChatPersonId != personId;
      state = state.copyWith(
        isTyping: false,
        chat: {...state.chat, personId: msgs},
        unread: isElsewhere ? {...state.unread, personId: true} : state.unread,
      );
      if (isElsewhere) {
        final p = personById(personId);
        if (p != null) {
          showNotification(
            AppNotificationData(
              personId: personId,
              title: p.name,
              body: reply,
              onTap: () => onOpenChatFromNotif?.call(personId),
            ),
          );
        }
      }
      _save();
    });
  }

  void toggleVisibleOnRadar() {
    final next = !state.visibleOnRadar;
    state = state.copyWith(visibleOnRadar: next);
    _save();
    showToast(next ? 'You are visible on the radar' : 'You are hidden from the radar');
    if (_backendOnline) {
      unawaited(_api.updateMe({'visibleOnRadar': next}).catchError((_) => <String, dynamic>{}));
    }
  }

  void toggleSocShowOnlyAfterCoffee() {
    final next = !state.socShowOnlyAfterCoffee;
    state = state.copyWith(socShowOnlyAfterCoffee: next);
    _save();
    if (_backendOnline) {
      unawaited(_api.updateMe({'socShowOnlyAfterCoffee': next}).catchError((_) => <String, dynamic>{}));
    }
  }

  void submitReport(String details) {
    final clean = details.trim();
    if (clean.isEmpty) return;
    showToast('Report sent. Thank you!');
    if (_backendOnline) {
      unawaited(_api.submitReport(clean).catchError((_) => <String, dynamic>{}));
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
    _incomingTimer?.cancel();
    _incomingTimer = null;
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
    _incomingTimer?.cancel();
    _incomingTimer = null;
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
