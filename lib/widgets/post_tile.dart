import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import 'common_widgets.dart';
import 'illustrations.dart';

/// A short version of a post for lists. Tapping it opens the post.
class PostTile extends StatelessWidget {
  final PostItem post;
  final UserProfile me;
  final VoidCallback onTap;

  const PostTile({
    super.key,
    required this.post,
    required this.me,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final photo = post.resolvedMedia
        .where((m) => m.type == PostMediaType.image && m.filePath != null)
        .firstOrNull
        ?.filePath;
    return GestureDetector(
      onTap: onTap,
      child: AppCard(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            PersonAvatar(personId: post.pid, size: 42, me: me),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    [
                      post.pid == me.id ? 'You' : post.authorName,
                      if (post.ts != null) formatAgo(post.ts!),
                    ].join(' · '),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    post.text.isEmpty ? 'Photo or video' : post.text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: AppColors.ink2),
                  ),
                ],
              ),
            ),
            if (photo != null) ...[
              const SizedBox(width: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  ApiClient.resolveMediaUrl(photo),
                  width: 52,
                  height: 52,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Posts from one place outside the home feed, loaded page by page.
class PostList extends StatefulWidget {
  final Future<({List<PostItem> posts, String? next})?> Function(String? before)
  load;
  final UserProfile me;
  final ValueChanged<PostItem> onOpenPost;
  final String emptyText;

  const PostList({
    super.key,
    required this.load,
    required this.me,
    required this.onOpenPost,
    required this.emptyText,
  });

  @override
  State<PostList> createState() => _PostListState();
}

class _PostListState extends State<PostList> {
  List<PostItem> _posts = const [];
  String? _next;
  bool _busy = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadPage);
  }

  Future<void> _loadPage() async {
    setState(() => _busy = true);
    final page = await widget.load(_next);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _failed = page == null;
      if (page != null) {
        _posts = [..._posts, ...page.posts];
        _next = page.next;
      }
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final post in _posts)
        PostTile(
          post: post,
          me: widget.me,
          onTap: () => widget.onOpenPost(post),
        ),
      if (_busy)
        const Padding(
          padding: EdgeInsets.all(20),
          child: Center(child: CircularProgressIndicator()),
        )
      else if (_failed || _next != null)
        TextButton(
          onPressed: _loadPage,
          child: Text(_failed ? 'Try again' : 'Show older posts'),
        )
      else if (_posts.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Text(
            widget.emptyText,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted),
          ),
        ),
    ],
  );
}
