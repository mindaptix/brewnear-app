import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/illustrations.dart';

class InboxScreen extends ConsumerWidget {
  final ValueChanged<Person> onOpenChat;

  const InboxScreen({super.key, required this.onOpenChat});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appProvider);
    final ids = state.accepted.keys.toList()
      ..sort(
        (a, b) =>
            (state.unread[b] == true ? 1 : 0) -
            (state.unread[a] == true ? 1 : 0),
      );

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AppIconButton(
                    icon: Icons.chevron_left_rounded,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const Text(
                    'Messages',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(width: 42),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 6),
              child: Text(
                'Chats open once a coffee is accepted.',
                style: TextStyle(fontSize: 13.5, color: AppColors.muted),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: ids.length,
                itemBuilder: (_, i) {
                  final id = ids[i];
                  final p = personById(id);
                  if (p == null) return const SizedBox.shrink();
                  final ms = state.chat[id] ?? [];
                  final last = ms.isNotEmpty ? ms.last : null;
                  final isUnread = state.unread[id] == true;

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onOpenChat(p),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          PersonAvatar(personId: id, size: 54, me: state.me),
                          const SizedBox(width: 12),
                          Expanded(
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
                                Text(
                                  last != null
                                      ? '${last.f == 'me' ? 'You: ' : ''}${last.x}'
                                      : 'Say hi and confirm the plan',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: isUnread
                                        ? AppColors.ink
                                        : AppColors.muted,
                                    fontWeight: isUnread
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                last?.timeText ?? '',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.muted,
                                ),
                              ),
                              if (isUnread) ...[
                                const SizedBox(height: 6),
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: const BoxDecoration(
                                    color: AppColors.brand,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
