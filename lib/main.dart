import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firebase_options.dart';
import 'models/models.dart';
import 'screens/chat_screen.dart';
import 'screens/communities_screen.dart';
import 'screens/home_screen.dart';
import 'screens/inbox_screen.dart';
import 'screens/match_screen.dart';
import 'screens/me_screen.dart';
import 'screens/nearby_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/post_detail_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/requests_screen.dart';
import 'screens/saved_posts_screen.dart';
import 'screens/setup_screen.dart';
import 'screens/sign_in_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/terms_screen.dart';
import 'sheets/ask_sheet.dart';
import 'sheets/comments_sheet.dart';
import 'sheets/composer_sheet.dart';
import 'sheets/location_sheet.dart';
import 'sheets/notification_sheet.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';
import 'widgets/common_widgets.dart';

/// Sends crashes of released builds to Firebase, without any account details.
void _reportCrashes() {
  final crashlytics = FirebaseCrashlytics.instance;
  unawaited(crashlytics.setCrashlyticsCollectionEnabled(kReleaseMode));
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    crashlytics.recordFlutterFatalError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    crashlytics.recordError(error, stack, fatal: true);
    return true;
  };
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    _reportCrashes();
  } catch (error) {
    // Only notifications and crash reports need Firebase; the rest of the app must open.
    debugPrint('Firebase did not start: $error');
  }
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const ProviderScope(child: BrewNearApp()));
}

class BrewNearApp extends ConsumerStatefulWidget {
  const BrewNearApp({super.key});

  @override
  ConsumerState<BrewNearApp> createState() => _BrewNearAppState();
}

class _BrewNearAppState extends ConsumerState<BrewNearApp> {
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
  late final AppLifecycleListener _lifecycle;
  StreamSubscription<Uri>? _links;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier = ref.read(appProvider.notifier);
      void closeScreens() =>
          _navKey.currentState?.popUntil((route) => route.isFirst);
      notifier.onSessionEnded = closeScreens;
      notifier.onOpenChatFromNotif = (pid) {
        final p = personById(pid);
        if (p == null || ref.read(appProvider).activeChatPersonId == pid) {
          return;
        }
        closeScreens();
        _openChat(p);
      };
      notifier.onOpenPostFromLink = _openPost;
      notifier.onOpenPersonFromLink = _openPerson;
      _links = AppLinks().uriLinkStream.listen(
        notifier.openLink,
        onError: (_) {},
      );
    });
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(appProvider.notifier).resume(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _links?.cancel();
    super.dispose();
  }

  void _openSaved() {
    _navKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => SavedPostsScreen(onOpenPost: _openPost),
      ),
    );
  }

  void _openPerson(Person p) {
    _navKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          person: p,
          onAsk: () => _openAskSheet(p),
          onOpenChat: () => _openChat(p),
          onOpenMap: () {
            _navKey.currentState?.popUntil((r) => r.isFirst);
            ref.read(appProvider.notifier).setTab(1);
          },
        ),
      ),
    );
  }

  void _openAskSheet(Person p) {
    final state = ref.read(appProvider);
    if (state.accepted[p.id] == true) {
      _openChat(p);
      return;
    }
    if (state.inReq[p.id] == 'wait') {
      _navKey.currentState?.popUntil((route) => route.isFirst);
      ref.read(appProvider.notifier)
        ..setReqTab('in')
        ..setTab(2)
        ..showToast('${p.firstName} already asked you');
      return;
    }
    if (state.sent[p.id] != null) {
      _openPerson(p);
      return;
    }
    final ctx = _navKey.currentContext;
    if (ctx == null) return;
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AskSheet(person: p),
    );
  }

  void _openMatch(Person p) {
    _navKey.currentState?.push(
      MaterialPageRoute(
        builder: (ctx) => MatchScreen(
          person: p,
          onOpenChat: () {
            Navigator.of(ctx).pop();
            _openChat(p);
          },
        ),
      ),
    );
  }

  void _openChat(Person p) {
    _navKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) =>
            ChatScreen(person: p, onOpenPerson: () => _openPerson(p)),
      ),
    );
  }

  void _openInbox() {
    _navKey.currentState?.push(
      MaterialPageRoute(builder: (_) => InboxScreen(onOpenChat: _openChat)),
    );
  }

  void _openCommunities() {
    _navKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) =>
            CommunitiesScreen(onOpenCommunity: _openCommunityDetail),
      ),
    );
  }

  void _openCommunityDetail(Community c) {
    _navKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => CommunityDetailScreen(
          community: c,
          onOpenPerson: _openPerson,
          onOpenPost: _openPost,
          onCompose: () => _openComposer(c.id),
        ),
      ),
    );
  }

  void _openPrivacy() {
    _navKey.currentState?.push(
      MaterialPageRoute(builder: (_) => const PrivacyScreen()),
    );
  }

  void _openComposer([String communityId = '']) {
    final ctx = _navKey.currentContext;
    if (ctx == null) return;
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ComposerSheet(communityId: communityId),
    );
  }

  void _openComments(PostItem post) {
    final ctx = _navKey.currentContext;
    if (ctx == null) return;
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CommentsSheet(post: post),
    );
  }

  void _openPost(PostItem post) {
    _navKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => PostDetailScreen(
          initialPost: post,
          onOpenPerson: _openPerson,
          onAskPerson: _openAskSheet,
          onOpenChat: _openChat,
          onOpenComments: _openComments,
        ),
      ),
    );
  }

  void _openLocationPrompt() {
    final ctx = _navKey.currentContext;
    if (ctx == null) return;
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const LocationSheet(),
    );
  }

  Future<void> _openNotificationPrompt() async {
    final ctx = _navKey.currentContext;
    if (ctx == null) return;
    await showModalBottomSheet<bool>(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const NotificationSheet(),
    );
    ref.read(appProvider.notifier).registerPush();
    if (!mounted) return;
    final state = ref.read(appProvider);
    if (state.route == AppRoute.main && !state.hasLocation) {
      _openLocationPrompt();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appProvider);
    final notifier = ref.read(appProvider.notifier);

    ref.listen<AppState>(appProvider, (prev, next) {
      if (next.route == AppRoute.main &&
          !next.showHomeSkeleton &&
          !next.locationPromptedThisSession) {
        final justSignedUp = prev != null && !prev.onboarded && next.onboarded;
        notifier.markLocationPrompted();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          if (justSignedUp) {
            _openNotificationPrompt();
          }
        });
      }
    });

    return MaterialApp(
      title: 'BrewNear',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      navigatorKey: _navKey,
      home: switch (state.route) {
        AppRoute.splash => const SplashScreen(),
        AppRoute.onboard => const OnboardingScreen(),
        AppRoute.setup => const SetupScreen(),
        AppRoute.signIn => const SignInScreen(),
        AppRoute.main when !state.me.termsAccepted => const TermsScreen(),
        AppRoute.main => _MainShell(
          onOpenPerson: _openPerson,
          onAskPerson: _openAskSheet,
          onOpenMatch: _openMatch,
          onOpenChat: _openChat,
          onOpenInbox: _openInbox,
          onOpenCommunities: _openCommunities,
          onOpenCommunity: _openCommunityDetail,
          onOpenPrivacy: _openPrivacy,
          onOpenSaved: _openSaved,
          onOpenComposer: _openComposer,
          onOpenComments: _openComments,
          onOpenPost: _openPost,
          onOpenLocation: _openLocationPrompt,
        ),
      },
      builder: (context, child) {
        return Stack(
          children: [
            ?child,
            // In-app glassmorphic notification banner
            if (state.currentNotification != null)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Material(
                  color: Colors.transparent,
                  child: InAppNotificationBanner(
                    data: state.currentNotification!,
                    me: state.me,
                    onTap: () => state.currentNotification?.onTap?.call(),
                    onDismiss: notifier.dismissNotification,
                  ),
                ),
              ),
            // Bottom toast
            if (state.currentToast != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 92,
                child: Material(
                  color: Colors.transparent,
                  child: BrewToast(message: state.currentToast!),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _MainShell extends ConsumerWidget {
  final ValueChanged<Person> onOpenPerson;
  final ValueChanged<Person> onAskPerson;
  final ValueChanged<Person> onOpenMatch;
  final ValueChanged<Person> onOpenChat;
  final VoidCallback onOpenInbox;
  final VoidCallback onOpenCommunities;
  final ValueChanged<Community> onOpenCommunity;
  final VoidCallback onOpenPrivacy;
  final VoidCallback onOpenSaved;
  final VoidCallback onOpenComposer;
  final ValueChanged<PostItem> onOpenComments;
  final ValueChanged<PostItem> onOpenPost;
  final VoidCallback onOpenLocation;

  const _MainShell({
    required this.onOpenPerson,
    required this.onAskPerson,
    required this.onOpenMatch,
    required this.onOpenChat,
    required this.onOpenInbox,
    required this.onOpenCommunities,
    required this.onOpenCommunity,
    required this.onOpenPrivacy,
    required this.onOpenSaved,
    required this.onOpenComposer,
    required this.onOpenComments,
    required this.onOpenPost,
    required this.onOpenLocation,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appProvider);
    final notifier = ref.read(appProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (state.offline)
              Material(
                color: AppColors.esp,
                child: InkWell(
                  onTap: notifier.resume,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Center(
                      child: Text(
                        'Connection problem. Retrying… Tap to try now',
                        style: TextStyle(color: Colors.white, fontSize: 12.5),
                      ),
                    ),
                  ),
                ),
              ),
            Expanded(
              child: IndexedStack(
                index: state.mainTab,
                children: [
                  HomeScreen(
                    onOpenPerson: onOpenPerson,
                    onAskPerson: onAskPerson,
                    onOpenChat: onOpenChat,
                    onOpenCommunity: onOpenCommunity,
                    onOpenCommunities: onOpenCommunities,
                    onOpenComposer: onOpenComposer,
                    onOpenComments: onOpenComments,
                    onOpenPost: onOpenPost,
                    onOpenLocation: onOpenLocation,
                  ),
                  NearbyScreen(
                    onOpenPerson: onOpenPerson,
                    onAskPerson: onAskPerson,
                    onOpenLocation: onOpenLocation,
                  ),
                  RequestsScreen(
                    onOpenPerson: onOpenPerson,
                    onOpenMatch: onOpenMatch,
                    onOpenChat: onOpenChat,
                    onOpenInbox: onOpenInbox,
                  ),
                  MeScreen(
                    onOpenPrivacy: onOpenPrivacy,
                    onOpenSaved: onOpenSaved,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BrewBottomNav(
        currentTab: state.mainTab,
        pendingCount: state.pendingReceivedCount,
        onSelectTab: notifier.setTab,
        onTapPost: onOpenComposer,
      ),
    );
  }
}
