import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/illustrations.dart';

class SavedPostsScreen extends ConsumerWidget {
  final ValueChanged<PostItem> onOpenPost;
  const SavedPostsScreen({super.key, required this.onOpenPost});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appProvider);
    final posts = state.allPosts.where((p) => state.saved[p.id] == true);
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.canvas,
        title: const Text(
          'Saved posts',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      body: posts.isEmpty
          ? const Center(
              child: Text(
                'Posts you save will be here.',
                style: TextStyle(color: AppColors.muted),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                for (final post in posts)
                  GestureDetector(
                    onTap: () => onOpenPost(post),
                    child: AppCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          PersonAvatar(
                            personId: post.pid,
                            size: 42,
                            me: state.me,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  post.authorName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  post.text.isEmpty
                                      ? 'Photo or video'
                                      : post.text,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.ink2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
