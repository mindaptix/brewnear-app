import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:brewnear/main.dart';
import 'package:brewnear/models/models.dart';
import 'package:brewnear/screens/post_detail_screen.dart';
import 'package:brewnear/screens/profile_screen.dart';
import 'package:brewnear/sheets/ask_sheet.dart';
import 'package:brewnear/state/app_state.dart';
import 'package:brewnear/widgets/common_widgets.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('BrewNear renders splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: BrewNearApp()));
    expect(find.textContaining('Coffee with the people next door'), findsOneWidget);
  });

  testWidgets('AskSheet sends kind, slot, and note into Riverpod state', (WidgetTester tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final person = personById('p1')!;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(body: AskSheet(person: person)),
        ),
      ),
    );

    await tester.tap(find.text('Chai'));
    await tester.ensureVisible(find.text('Tomorrow 11 AM'));
    await tester.tap(find.text('Tomorrow 11 AM'));
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'Let us catch up on D2C!');
    await tester.pump();

    await tester.ensureVisible(find.text('Send chai request'));
    await tester.tap(find.text('Send chai request'));
    await tester.pump(const Duration(seconds: 12));

    final state = container.read(appProvider);
    expect(state.sent['p1'], 'chai');
    expect(state.outNotes['p1'], ['chai', 'Tomorrow 11 AM', 'Let us catch up on D2C!']);
    expect(state.accepted['p1'], isTrue);
  });

  testWidgets('Prompts for current location when entering main app', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'brewnear-live-1': '{"onboarded": true}',
    });

    await tester.pumpWidget(const ProviderScope(child: BrewNearApp()));
    await tester.pump();
    // Let splash timer + home skeleton + bottom sheet slide-up finish
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 800));
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Where are you right now?'), findsOneWidget);
    expect(find.text('Use current location'), findsOneWidget);

    // Closing the sheet dismisses the prompt
    await tester.tap(find.byIcon(Icons.close_rounded));
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(seconds: 20));

    expect(find.text('Where are you right now?'), findsNothing);
  });

  testWidgets('PostDetailScreen displays Instagram-style media carousel and grid toggle', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: PostDetailScreen(
            initialPost: kSamplePosts.first,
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
  });

  testWidgets('ProfileScreen shows shimmer skeleton then profile details', (WidgetTester tester) async {
    final p = personById('p1')!;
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

  test('AppNotifier signOut clears stored token and routes to onboarding', () async {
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
  });
}
