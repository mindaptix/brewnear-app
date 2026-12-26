import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:brewnear/main.dart';
import 'package:brewnear/models/models.dart';
import 'package:brewnear/screens/post_detail_screen.dart';
import 'package:brewnear/screens/profile_screen.dart';
import 'package:brewnear/screens/setup_screen.dart';
import 'package:brewnear/screens/sign_in_screen.dart';
import 'package:brewnear/services/api_client.dart';
import 'package:brewnear/services/social_links.dart';
import 'package:brewnear/services/time_slots.dart';
import 'package:brewnear/sheets/ask_sheet.dart';
import 'package:brewnear/sheets/notification_sheet.dart';
import 'package:brewnear/state/app_state.dart';
import 'package:brewnear/widgets/common_widgets.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('BrewNear renders splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: BrewNearApp()));
    expect(
      find.textContaining('Coffee with the people next door'),
      findsOneWidget,
    );
  });

  Future<ProviderContainer> pumpAskSheet(
    WidgetTester tester,
    MockClientHandler handler,
  ) async {
    SharedPreferences.setMockInitialValues({
      'brewnear-live-1': '{"onboarded": true}',
      'brewnear-auth-token': 'test-token',
    });
    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(
          ApiClient(client: MockClient(handler)),
        ),
      ],
    );
    addTearDown(container.dispose);
    final person = Person.fromJson({'id': 'p1', 'name': 'Alex'});
    container.read(appProvider);
    await tester.pump(const Duration(seconds: 1));
    setLivePeople([person]);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => AskSheet(person: person),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return container;
  }

  /// Lets the live-chat connection timers run out.
  Future<void> closeSession(
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.pump(const Duration(seconds: 25));
  }

  testWidgets('AskSheet sends the chosen request without faking acceptance', (
    tester,
  ) async {
    Map<String, dynamic>? sent;
    final container = await pumpAskSheet(tester, (request) async {
      if (request.method == 'POST') {
        sent = jsonDecode(request.body) as Map<String, dynamic>;
      }
      return http.Response('{}', 200);
    });
    final slot = upcomingSlots()[1];

    await tester.tap(find.text('Chai'));
    await tester.ensureVisible(find.text(slot));
    await tester.tap(find.text(slot));
    await tester.pump();
    await tester.ensureVisible(find.text('Send chai request'));
    await tester.tap(find.text('Send chai request'));
    await tester.pump(const Duration(seconds: 12));
    await tester.pumpAndSettle();

    expect(sent.toString(), contains(slot));
    expect(container.read(appProvider).sent['p1'], 'chai');
    expect(container.read(appProvider).accepted['p1'], isNull);
    expect(find.byType(AskSheet), findsNothing);
    await closeSession(tester, container);
  });

  testWidgets('AskSheet stays open and records nothing when sending fails', (
    tester,
  ) async {
    var posts = 0;
    final container = await pumpAskSheet(tester, (request) async {
      if (request.method != 'POST') return http.Response('{}', 200);
      posts++;
      return http.Response('{"error":"Try later"}', 500);
    });

    await tester.ensureVisible(find.text('Send coffee request'));
    await tester.tap(find.text('Send coffee request'));
    await tester.pump(const Duration(seconds: 12));
    await tester.pumpAndSettle();

    expect(posts, 1);
    expect(find.byType(AskSheet), findsOneWidget);
    expect(container.read(appProvider).sent['p1'], isNull);
    await closeSession(tester, container);
  });

  test('time slots are never in the past', () {
    final lateEvening = DateTime(2026, 12, 31, 23);
    expect(upcomingSlots(lateEvening).first, 'Fri 1 Jan, 11:00 AM');
    expect(
      upcomingSlots(DateTime(2026, 6, 1, 10)).first,
      'Mon 1 Jun, 11:00 AM',
    );
  });

  test('social links open only on their own network', () {
    expect(
      socialUri('ig', '@alex').toString(),
      'https://www.instagram.com/alex',
    );
    expect(
      socialUri('li', 'linkedin.com/in/alex').toString(),
      'https://linkedin.com/in/alex',
    );
    expect(socialUri('ig', 'https://evil.example/instagram.com'), isNull);
    expect(socialUri('ig', 'https://instagram.com.evil.example/x'), isNull);
    expect(socialUri('yt', ''), isNull);
  });

  testWidgets('Opens location picker from the home header', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'brewnear-live-1': '{"onboarded": true}',
      'brewnear-auth-token': 'test-token',
    });

    await tester.pumpWidget(const ProviderScope(child: BrewNearApp()));
    await tester.pump();
    // Let splash timer and home skeleton finish.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 800));
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Choose your location'), findsNothing);
    expect(find.text('YOUR LOCATION'), findsOneWidget);
    await tester.tap(find.text('YOUR LOCATION'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Choose your location'), findsOneWidget);
    expect(find.text('Use current location'), findsOneWidget);

    // Closing the sheet dismisses the prompt
    await tester.tap(find.byIcon(Icons.close_rounded));
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(seconds: 20));

    expect(find.text('Choose your location'), findsNothing);
  });

  testWidgets(
    'PostDetailScreen displays Instagram-style media carousel and grid toggle',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: PostDetailScreen(
              initialPost: const PostItem(
                id: 'f0',
                pid: 'p1',
                text: 'Post',
                likes: 184,
                media: [
                  PostMedia(type: PostMediaType.scene, scene: 'cake'),
                  PostMedia(type: PostMediaType.scene, scene: 'desk'),
                  PostMedia(type: PostMediaType.scene, scene: 'stage'),
                ],
              ),
              onOpenPerson: (_) {},
              onAskPerson: (_) {},
              onOpenChat: (_) {},
              onOpenComments: (_) {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Posts'), findsOneWidget);
      expect(find.text('1/3'), findsOneWidget);
      expect(find.text('184 likes'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.grid_view_rounded));
      await tester.pump();

      expect(find.text('Photos & Videos'), findsOneWidget);
    },
  );

  testWidgets('ProfileScreen shows shimmer skeleton then profile details', (
    WidgetTester tester,
  ) async {
    final p = Person.fromJson({'id': 'p1', 'name': 'Alex'});
    setLivePeople([p]);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: ProfileScreen(
            person: p,
            onAsk: () {},
            onOpenChat: () {},
            onOpenMap: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(ShimmerScope), findsOneWidget);

    // Let minimum skeleton delay + network timeout finish
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(find.text(p.name), findsOneWidget);
    expect(find.text('About'), findsOneWidget);
  });

  test(
    'AppNotifier signOut clears stored token and routes to onboarding',
    () async {
      SharedPreferences.setMockInitialValues({
        'brewnear-auth-token': 'stale-token-123',
        'brewnear-live-1': '{"onboarded": true}',
      });
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container.read(appProvider.notifier).signOut();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('brewnear-auth-token'), isNull);
      expect(prefs.getString('brewnear-live-1'), isNull);
      expect(container.read(appProvider).route, AppRoute.onboard);
    },
  );

  testWidgets('SetupScreen requires profile and account fields', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: SetupScreen())),
    );

    expect(
      find.textContaining('Full name', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining('Designation', findRichText: true),
      findsOneWidget,
    );
    expect(find.textContaining('Company', findRichText: true), findsOneWidget);
    expect(find.textContaining('About', findRichText: true), findsOneWidget);
    expect(find.text('Step 1 of 3'), findsNothing);

    // Submitting empty form shows validation errors
    await tester.ensureVisible(find.text('Start exploring'));
    await tester.tap(find.text('Start exploring'));
    await tester.pump(const Duration(seconds: 3));

    expect(find.text('Full name is required'), findsOneWidget);
    expect(find.text('Designation is required'), findsOneWidget);
    expect(find.text('Company is required'), findsOneWidget);
    expect(find.text('About is required'), findsOneWidget);
    expect(find.text('Please confirm this to join'), findsOneWidget);
  });

  testWidgets('NotificationSheet renders Zepto/Blinkit-style prompt', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: NotificationSheet())),
    );

    expect(find.text('Turn on notifications'), findsOneWidget);
    expect(find.text('Allow Notifications'), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);
  });

  testWidgets('Sign in validates credentials and toggles password visibility', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: SignInScreen())),
    );

    expect(find.text('Good to see you again.'), findsOneWidget);
    await tester.ensureVisible(find.text('Sign in').last);
    await tester.tap(find.text('Sign in').last);
    await tester.pump();
    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(find.text('Enter your password'), findsWidgets);

    final password = find.byType(TextFormField).last;
    final passwordField = find.descendant(
      of: password,
      matching: find.byType(TextField),
    );
    expect(tester.widget<TextField>(passwordField).obscureText, isTrue);
    await tester.ensureVisible(find.byTooltip('Show password'));
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(tester.widget<TextField>(passwordField).obscureText, isFalse);
  });
}
