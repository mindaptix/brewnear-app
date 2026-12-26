import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../sheets/plan_sheet.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/illustrations.dart';

class RequestsScreen extends ConsumerWidget {
  final ValueChanged<Person> onOpenPerson;
  final ValueChanged<Person> onOpenMatch;
  final ValueChanged<Person> onOpenChat;
  final VoidCallback onOpenInbox;

  const RequestsScreen({
    super.key,
    required this.onOpenPerson,
    required this.onOpenMatch,
    required this.onOpenChat,
    required this.onOpenInbox,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appProvider);
    final notifier = ref.read(appProvider.notifier);
    final inc = state.inReq.keys
        .where((id) => state.inReq[id] == 'wait')
        .toList();
    final out = state.sent.keys.toList();
    final planned = state.plans.keys.where((id) => personById(id) != null);
    final toAnswer = planned
        .where((id) => state.plans[id]!.needsAnswer)
        .toList();
    final upcomingIds = planned
        .where((id) => state.plans[id]!.upcoming)
        .toList();

    final notes = state.inNotes;

    return Column(
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Coffee',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
              AppIconButton(
                icon: Icons.chat_bubble_outline_rounded,
                badgeCount: state.unreadChatsCount,
                onTap: onOpenInbox,
              ),
            ],
          ),
        ),

        // Segmented control
        Container(
          margin: const EdgeInsets.fromLTRB(20, 2, 20, 14),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFEFE6DC),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              _segTab(
                'Received (${state.pendingReceivedCount})',
                'in',
                state,
                notifier,
              ),
              _segTab('Sent (${out.length})', 'out', state, notifier),
            ],
          ),
        ),

        // List
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              if (state.reqTab == 'in' && inc.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 30, vertical: 36),
                  child: Text(
                    'No requests yet. When someone asks you out for a coffee, it shows up here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, fontSize: 14.5),
                  ),
                )
              else if (state.reqTab == 'in')
                ...inc.map(
                  (id) => _buildRequestCard(id, true, notes, state, notifier),
                )
              else if (out.isNotEmpty)
                ...out.map(
                  (id) => _buildRequestCard(id, false, notes, state, notifier),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 30,
                    vertical: 36,
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.coffee_rounded,
                        size: 42,
                        color: AppColors.brand,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'No requests sent yet. Find someone on the radar and ask them out for a coffee.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      BrewButton(
                        label: 'Open radar',
                        small: true,
                        onTap: () => notifier.setTab(1),
                      ),
                    ],
                  ),
                ),

              // Past meetups that still need an answer
              if (toAnswer.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 10),
                  child: Text(
                    'Did you meet?',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
                for (final id in toAnswer)
                  _answerCard(personById(id)!, state, notifier),
              ],

              // Upcoming
              if (upcomingIds.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 10),
                  child: Text(
                    'Your plans',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
                ...upcomingIds.map((id) {
                  final p = personById(id)!;
                  final plan = state.plans[id]!;
                  final k = kindById(plan.kind);
                  return AppCard(
                    margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => onOpenPerson(p),
                          child: PersonAvatar(
                            personId: id,
                            size: 44,
                            me: state.me,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => onOpenPerson(p),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${k.label} with ${p.firstName}',
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  plan.summary,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        AppIconButton(
                          icon: Icons.chat_bubble_outline_rounded,
                          onTap: () => onOpenChat(p),
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'Plan options',
                          icon: const Icon(Icons.more_vert_rounded),
                          onSelected: (action) => action == 'change'
                              ? showPlanSheet(context, p)
                              : confirmCancelPlan(context, ref, p),
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'change',
                              child: Text('Change time or place'),
                            ),
                            PopupMenuItem(
                              value: 'cancel',
                              child: Text('Cancel plan'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _answerCard(Person p, AppState state, AppNotifier notifier) {
    final plan = state.plans[p.id]!;
    return AppCard(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PersonAvatar(personId: p.id, size: 44, me: state.me),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${kindById(plan.kind).label} with ${p.firstName}',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      plan.summary,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: BrewButton(
                  label: 'No',
                  variant: BrewButtonVariant.ghost,
                  small: true,
                  onTap: () => notifier.answerMet(p.id, false),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: BrewButton(
                  label: 'Yes, we met',
                  icon: Icons.check_rounded,
                  small: true,
                  onTap: () => notifier.answerMet(p.id, true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _segTab(
    String label,
    String key,
    AppState state,
    AppNotifier notifier,
  ) {
    final active = state.reqTab == key;
    return Expanded(
      child: GestureDetector(
        onTap: () => notifier.setReqTab(key),
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: const Color(0xFF2B1D16).withValues(alpha: 0.08),
                      blurRadius: 8,
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: active ? AppColors.ink : AppColors.ink2,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRequestCard(
    String id,
    bool isIncoming,
    Map<String, List<String>> notes,
    AppState state,
    AppNotifier notifier,
  ) {
    final p = personById(id);
    if (p == null) return const SizedBox.shrink();

    final info = isIncoming
        ? (notes[id] ?? ['coffee', '', ''])
        : (state.outNotes[id] ?? [state.sent[id] ?? 'coffee', '', '']);
    final k = kindById(info[0]);
    final slot = info[1];
    final note = info.length > 2 ? info[2] : '';
    final place = info.length > 3 ? info[3] : '';

    return AppCard(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => onOpenPerson(p),
                child: PersonAvatar(personId: id, size: 50, me: state.me),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () => onOpenPerson(p),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.muted,
                          ),
                          children: [
                            TextSpan(text: '${p.role}, ${p.co} · '),
                            TextSpan(
                              text: formatDist(p.dist),
                              style: const TextStyle(
                                color: AppColors.brandDeep,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.brandSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Waiting',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.brandDeep,
                  ),
                ),
              ),
            ],
          ),
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(vertical: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: k.bg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(k.icon, size: 18, color: k.color),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        [
                          k.label,
                          slot,
                          place,
                        ].where((t) => t.isNotEmpty).join(' · '),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                if (note.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    '"$note"',
                    style: const TextStyle(fontSize: 13.5, height: 1.4),
                  ),
                ],
              ],
            ),
          ),
          if (isIncoming)
            Row(
              children: [
                Expanded(
                  child: BrewButton(
                    label: 'Not now',
                    variant: BrewButtonVariant.ghost,
                    small: true,
                    onTap: () => notifier.declineIncomingRequest(id),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: BrewButton(
                    label: 'Accept',
                    icon: Icons.check_rounded,
                    small: true,
                    onTap: () async {
                      if (await notifier.acceptIncomingRequest(id)) {
                        onOpenMatch(p);
                      }
                    },
                  ),
                ),
              ],
            )
          else
            BrewButton(
              label: 'Take back request',
              variant: BrewButtonVariant.ghost,
              small: true,
              fullWidth: true,
              onTap: () => notifier.withdrawRequest(id),
            ),
        ],
      ),
    );
  }
}
