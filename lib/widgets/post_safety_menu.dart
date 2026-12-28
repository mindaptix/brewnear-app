import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../sheets/safety_actions.dart';

/// Report or block from someone else's post.
class PostSafetyMenu extends ConsumerWidget {
  final PostItem post;
  final Person? person;
  const PostSafetyMenu({super.key, required this.post, this.person});

  @override
  Widget build(BuildContext context, WidgetRef ref) => PopupMenuButton<String>(
    tooltip: 'Post options',
    icon: const Icon(Icons.more_horiz_rounded),
    onSelected: (action) async {
      if (action == 'report') {
        await showReportDialog(
          context,
          ref,
          targetId: post.pid,
          postId: post.id,
        );
        return;
      }
      final author =
          person ?? Person.fromJson({'id': post.pid, 'name': post.authorName});
      final navigator = Navigator.of(context);
      if (await confirmBlock(context, ref, author)) {
        navigator.popUntil((route) => route.isFirst);
      }
    },
    itemBuilder: (_) => const [
      PopupMenuItem(value: 'report', child: Text('Report post')),
      PopupMenuItem(value: 'block', child: Text('Block this person')),
    ],
  );
}
