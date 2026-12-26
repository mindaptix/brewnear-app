import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/post_tile.dart';

class SavedPostsScreen extends ConsumerWidget {
  final ValueChanged<PostItem> onOpenPost;
  const SavedPostsScreen({super.key, required this.onOpenPost});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    backgroundColor: AppColors.canvas,
    appBar: AppBar(
      backgroundColor: AppColors.canvas,
      title: const Text(
        'Saved posts',
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
      ),
    ),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: PostList(
        load: (before) => ref
            .read(appProvider.notifier)
            .fetchPosts(savedOnly: true, before: before),
        me: ref.watch(appProvider.select((s) => s.me)),
        onOpenPost: onOpenPost,
        emptyText: 'Posts you save will be here.',
      ),
    ),
  );
}
