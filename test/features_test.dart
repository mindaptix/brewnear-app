import 'dart:convert';

import 'package:brewnear/models/models.dart';
import 'package:brewnear/services/api_client.dart';
import 'package:brewnear/state/app_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> post(String id) => {
  'id': id,
  'pid': 'p1',
  'text': id,
  'likes': 0,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final calls = <String>[];

  /// A signed-in app whose server answers from [answers], or with `{}`.
  Future<AppNotifier> signedIn(Map<String, Object> answers) async {
    calls.clear();
    SharedPreferences.setMockInitialValues({
      'brewnear-live-1': '{"onboarded": true}',
      'brewnear-auth-token': 'test-token',
    });
    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(
          ApiClient(
            client: MockClient((request) async {
              final path = request.url.path.replaceFirst('/api', '');
              final query = request.url.query;
              final call =
                  '${request.method} $path${query.isEmpty ? '' : '?$query'}';
              calls.add(call);
              return http.Response(jsonEncode(answers[call] ?? {}), 200);
            }),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    final notifier = container.read(appProvider.notifier);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await notifier.sync();
    return notifier;
  }

  test('a plan is upcoming, then asks for an answer, then is over', () {
    final soon = DateTime.now().add(const Duration(hours: 2));
    final plan = MeetPlan.fromJson({
      'kind': 'chai',
      'slot': 'Today',
      'place': 'Blue Tokai',
      'slotAt': soon.millisecondsSinceEpoch,
      'status': 'active',
    });
    expect(plan.upcoming, isTrue);
    expect(plan.summary, 'Today · Blue Tokai');
    expect(MeetPlan.fromJson(plan.toJson()).upcoming, isTrue);

    final old = plan.copyWith(
      at: DateTime.now().subtract(const Duration(hours: 2)),
    );
    expect(old.upcoming, isFalse);
    expect(old.needsAnswer, isTrue);
    expect(old.copyWith(status: 'done').needsAnswer, isFalse);
    expect(plan.copyWith(status: 'cancelled').upcoming, isFalse);
  });

  test('older accounts must accept the terms', () {
    expect(UserProfile.fromJson({'termsAccepted': false}).termsAccepted, false);
    expect(UserProfile.fromJson({'termsAccepted': true}).termsAccepted, true);
  });

  test('a sent request can be taken back', () async {
    final notifier = await signedIn({
      'GET /requests': {
        'incoming': [],
        'outgoing': [
          {
            'personId': 'p1',
            'person': {'id': 'p1', 'name': 'Alex'},
            'kind': 'chai',
            'status': 'wait',
          },
        ],
      },
    });
    expect(notifier.state.sent['p1'], 'chai');
    expect(await notifier.withdrawRequest('p1'), isTrue);
    expect(calls, contains('DELETE /requests/p1'));
    expect(notifier.state.sent, isEmpty);
  });

  test('a cancelled plan keeps the chat and allows a new request', () async {
    final notifier = await signedIn({
      'GET /plans/upcoming': {
        'plans': [
          {
            'personId': 'p1',
            'person': {'id': 'p1', 'name': 'Alex'},
            'kind': 'coffee',
            'slotAt': DateTime.now()
                .add(const Duration(days: 1))
                .millisecondsSinceEpoch,
            'status': 'active',
          },
        ],
      },
    });
    expect(notifier.state.canAsk('p1'), isFalse);
    expect(await notifier.cancelPlan('p1'), isTrue);
    expect(calls, contains('DELETE /plans/p1'));
    expect(notifier.state.accepted['p1'], isTrue);
    expect(notifier.state.plans['p1']!.upcoming, isFalse);
    expect(notifier.state.canAsk('p1'), isTrue);
  });

  test('older posts follow the first page and stay after a refresh', () async {
    final notifier = await signedIn({
      'GET /posts': {
        'posts': [post('a'), post('b')],
        'next': 'b',
      },
      'GET /posts?before=b': {
        'posts': [post('c')],
        'next': null,
      },
    });
    List<String> ids() => notifier.state.userPosts.map((p) => p.id).toList();
    expect(ids(), ['a', 'b']);
    await notifier.loadMorePosts();
    expect(ids(), ['a', 'b', 'c']);
    expect(notifier.state.postsNext, isNull);
    await notifier.sync();
    expect(ids(), ['a', 'b', 'c']);
    expect(notifier.state.postsNext, isNull);
  });

  test('a comment can be deleted', () async {
    final notifier = await signedIn({
      'GET /posts/a/comments': {
        'comments': [
          {'id': 'k1', 'x': 'Hi', 'ts': 1, 'pid': 'p1'},
          {'id': 'k2', 'x': 'Yo', 'ts': 2, 'pid': 'p1'},
        ],
      },
    });
    await notifier.loadComments('a');
    expect(await notifier.deleteComment('a', 'k1'), isTrue);
    expect(notifier.state.comments['a']!.map((c) => c.id), ['k2']);
  });

  test('a new community is joined and shown first', () async {
    final notifier = await signedIn({
      'POST /communities': {
        'community': {'id': 'c9', 'name': 'Runners', 'mine': true},
      },
    });
    final community = await notifier.createCommunity(
      name: 'Runners',
      about: 'Easy runs',
      when: '',
    );
    expect(community!.mine, isTrue);
    expect(notifier.state.communities.first.id, 'c9');
    expect(notifier.state.joined['c9'], isTrue);
  });
}
