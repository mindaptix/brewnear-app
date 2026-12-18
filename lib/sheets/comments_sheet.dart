import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/illustrations.dart';

class CommentsSheet extends ConsumerStatefulWidget {
  final PostItem post;

  const CommentsSheet({super.key, required this.post});

  @override
  ConsumerState<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends ConsumerState<CommentsSheet> {
  final TextEditingController _ctrl = TextEditingController();

  static const _pool = [
    ['p0', 'Congrats! Well deserved.'],
    ['p4', 'Love this. Coffee soon?'],
    ['p2', 'This is so cool to see from our building.'],
    ['p6', 'Sharing this with my team.'],
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _send() {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    ref.read(appProvider.notifier).addComment(widget.post.id, text);
    _ctrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appProvider);
    final base = widget.post.pid == 'me'
        ? <List<String>>[]
        : _pool.where((c) => c[0] != widget.post.pid).take(2).toList();
    final mine = state.comments[widget.post.id] ?? [];
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      padding: EdgeInsets.fromLTRB(20, 10, 20, 16 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 5,
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFDDD0C3),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Comments',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.line),
                  ),
                  child: const Icon(Icons.close_rounded, size: 18),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 320),
            child: (base.isEmpty && mine.isEmpty)
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 22),
                    child: Text(
                      'No comments yet. Be the first.',
                      style: TextStyle(color: AppColors.muted, fontSize: 14),
                    ),
                  )
                : ListView(
                    shrinkWrap: true,
                    children: [
                      ...base.map((c) {
                        final p = personById(c[0])!;
                        return _commentRow(c[0], p.name, p.role, c[1], state.me);
                      }),
                      ...mine.map((c) {
                        return _commentRow('me', state.me.name, formatAgo(c.ts), c.x, state.me);
                      }),
                    ],
                  ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: 'Add a comment',
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: const BorderSide(color: AppColors.line, width: 1.5),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: const BorderSide(color: AppColors.brand, width: 1.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _send,
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(color: AppColors.brand, shape: BoxShape.circle),
                  child: const Icon(Icons.send_rounded, color: Colors.white, size: 19),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _commentRow(String pid, String name, String sub, String body, UserProfile me) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PersonAvatar(personId: pid, size: 34, me: me),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RichText(
                    text: TextSpan(
                      style: const TextStyle(fontSize: 13, color: AppColors.ink),
                      children: [
                        TextSpan(text: name, style: const TextStyle(fontWeight: FontWeight.w800)),
                        TextSpan(
                          text: ' · $sub',
                          style: const TextStyle(color: AppColors.muted, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(body, style: const TextStyle(fontSize: 14, height: 1.4)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
