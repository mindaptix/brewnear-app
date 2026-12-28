import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../services/time_slots.dart';
import '../sheets/plan_sheet.dart';
import '../sheets/safety_actions.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/illustrations.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final Person person;
  final VoidCallback onOpenPerson;

  const ChatScreen({
    super.key,
    required this.person,
    required this.onOpenPerson,
  });

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _ctrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  late final AppNotifier _notifier;

  static const _quickReplies = [
    'On my way',
    'Running 5 min late',
    'Which café?',
    'See you there',
  ];

  @override
  void initState() {
    super.initState();
    _notifier = ref.read(appProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _notifier.openChat(widget.person.id);
      _scrollToBottom();
    });
  }

  void _scrollToBottom() {
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    Future.microtask(_notifier.closeChat);
    _ctrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _send([String? override]) {
    final text = (override ?? _ctrl.text).trim();
    if (text.isEmpty) return;
    if (override == null) _ctrl.clear();
    ref.read(appProvider.notifier).sendChatMessage(widget.person.id, text);
  }

  Future<void> _block() async {
    final navigator = Navigator.of(context);
    if (await confirmBlock(context, ref, widget.person)) {
      navigator.popUntil((route) => route.isFirst);
    }
  }

  Future<void> _changePlan() async {
    if (!await showPlanSheet(context, widget.person) || !mounted) return;
    final plan = ref.read(appProvider).plans[widget.person.id];
    if (plan != null) {
      _send('I changed our meetup to ${plan.summary}. Does that work?');
    }
  }

  void _showPlusActions() {
    final upcoming =
        ref.read(appProvider).plans[widget.person.id]?.upcoming == true;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: AppColors.canvas,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Quick actions',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.location_on_outlined,
                color: AppColors.brandDeep,
              ),
              title: const Text(
                'Suggest a café nearby',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                _send(
                  'Let’s meet at a café close to both of us. Any favourite?',
                );
              },
            ),
            if (upcoming || ref.read(appProvider).canAsk(widget.person.id))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.access_time_rounded,
                  color: AppColors.brandDeep,
                ),
                title: Text(
                  upcoming ? 'Change time or place' : 'Ask to meet again',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  upcoming
                      ? _changePlan()
                      : showAskSheet(context, widget.person);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appProvider);
    ref.listen<int>(
      appProvider.select((s) => s.chat[widget.person.id]?.length ?? 0),
      (_, _) => WidgetsBinding.instance.addPostFrameCallback(
        (_) => _scrollToBottom(),
      ),
    );

    final p = widget.person;
    final ms = state.chat[p.id] ?? [];
    final plan = state.plans[p.id] ?? const MeetPlan();
    final k = kindById(plan.kind);
    final planTitle = plan.upcoming
        ? '${k.label} accepted'
        : plan.status == 'cancelled'
        ? '${k.label} cancelled'
        : plan.needsAnswer
        ? 'Did you meet?'
        : 'Last ${k.label.toLowerCase()}';

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(bottom: BorderSide(color: AppColors.line)),
              ),
              child: Row(
                children: [
                  AppIconButton(
                    icon: Icons.chevron_left_rounded,
                    backgroundColor: Colors.transparent,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      onTap: widget.onOpenPerson,
                      child: Row(
                        children: [
                          PersonAvatar(personId: p.id, size: 44, me: state.me),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.name,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  [
                                    if (state.online[p.id] == true) '● Online',
                                    formatAway(p.dist),
                                  ].join(' · '),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: state.online[p.id] == true
                                        ? AppColors.ok
                                        : AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(
                      Icons.more_horiz_rounded,
                      color: AppColors.ink,
                    ),
                    color: AppColors.surface,
                    onSelected: (val) {
                      if (val == 'profile') {
                        widget.onOpenPerson();
                      } else if (val == 'change') {
                        _changePlan();
                      } else if (val == 'cancel') {
                        confirmCancelPlan(context, ref, p);
                      } else if (val == 'ask') {
                        showAskSheet(context, p);
                      } else if (val == 'report') {
                        showReportDialog(context, ref, person: p);
                      } else if (val == 'block') {
                        _block();
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'profile',
                        child: Text('View profile'),
                      ),
                      if (plan.upcoming) ...const [
                        PopupMenuItem(
                          value: 'change',
                          child: Text('Change time or place'),
                        ),
                        PopupMenuItem(
                          value: 'cancel',
                          child: Text('Cancel plan'),
                        ),
                      ] else if (state.canAsk(p.id))
                        const PopupMenuItem(
                          value: 'ask',
                          child: Text('Ask to meet again'),
                        ),
                      const PopupMenuItem(
                        value: 'report',
                        child: Text('Report'),
                      ),
                      const PopupMenuItem(value: 'block', child: Text('Block')),
                    ],
                  ),
                ],
              ),
            ),

            // Messages
            Expanded(
              child: ListView(
                controller: _scrollCtrl,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                children: [
                  // Pinned plan card
                  Container(
                    margin: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 8,
                    ),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.brandTint,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFF0B98B)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.brand,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(k.icon, color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                planTitle,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                plan.summary,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.ink2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (plan.needsAnswer) ...[
                          TextButton(
                            onPressed: () => _notifier.answerMet(p.id, false),
                            child: const Text('No'),
                          ),
                          TextButton(
                            onPressed: () => _notifier.answerMet(p.id, true),
                            child: const Text('Yes'),
                          ),
                        ],
                      ],
                    ),
                  ),

                  ...List.generate(ms.length, (i) {
                    final m = ms[i];
                    final isMe = m.f == 'me';
                    final day = m.ts == null
                        ? null
                        : formatDay(DateTime.fromMillisecondsSinceEpoch(m.ts!));
                    final before = i == 0 || ms[i - 1].ts == null
                        ? null
                        : formatDay(
                            DateTime.fromMillisecondsSinceEpoch(ms[i - 1].ts!),
                          );
                    final failed = m.status == MessageStatus.failed;
                    final mark = switch (m.status) {
                      MessageStatus.sending => 'Sending…',
                      MessageStatus.failed => 'Not sent · tap to retry',
                      MessageStatus.sent => m.read ? '✓✓' : '✓',
                    };
                    final bubble = Align(
                      alignment: isMe
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.78,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isMe ? AppColors.esp : AppColors.surface,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(20),
                            topRight: const Radius.circular(20),
                            bottomLeft: Radius.circular(isMe ? 20 : 6),
                            bottomRight: Radius.circular(isMe ? 6 : 20),
                          ),
                          border: isMe
                              ? null
                              : Border.all(color: AppColors.line),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.x,
                              style: TextStyle(
                                fontSize: 14.5,
                                height: 1.4,
                                color: isMe ? Colors.white : AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              isMe ? '${m.timeText}  $mark' : m.timeText,
                              style: TextStyle(
                                fontSize: 10.5,
                                color: (isMe ? Colors.white : AppColors.ink)
                                    .withValues(alpha: 0.55),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (day != null && day != before)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              day == formatDay(DateTime.now()) ? 'Today' : day,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.muted,
                              ),
                            ),
                          ),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: failed
                              ? () => _notifier.retryChatMessage(p.id, m)
                              : null,
                          child: bubble,
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),

            // Quick replies
            SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                scrollDirection: Axis.horizontal,
                itemCount: _quickReplies.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (_, i) {
                  final q = _quickReplies[i];
                  return GestureDetector(
                    onTap: () => _send(q),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Text(
                        q,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink2,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Input bar
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.line)),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _showPlusActions,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.canvas,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Message ${p.firstName}',
                        filled: true,
                        fillColor: AppColors.canvas,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: const BorderSide(
                            color: AppColors.line,
                            width: 1.5,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: const BorderSide(
                            color: AppColors.brand,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _send(),
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: const BoxDecoration(
                        color: AppColors.brand,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
