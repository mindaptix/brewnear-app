import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../services/share_helper.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/illustrations.dart';

class PostDetailScreen extends ConsumerStatefulWidget {
  final PostItem initialPost;
  final ValueChanged<Person> onOpenPerson;
  final ValueChanged<Person> onAskPerson;
  final ValueChanged<Person> onOpenChat;
  final ValueChanged<PostItem> onOpenComments;

  const PostDetailScreen({
    super.key,
    required this.initialPost,
    required this.onOpenPerson,
    required this.onAskPerson,
    required this.onOpenChat,
    required this.onOpenComments,
  });

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  bool _gridMode = false;
  final Set<String> _saved = {};
  final Set<String> _deleted = {};

  List<PostItem> _authorPosts(AppState state) {
    final pid = widget.initialPost.pid;
    final list = state.allPosts
        .where((p) => p.pid == pid && !_deleted.contains(p.id))
        .toList();
    if (!_deleted.contains(widget.initialPost.id) &&
        !list.any((p) => p.id == widget.initialPost.id)) {
      list.insert(0, widget.initialPost);
    }
    // Put tapped post first so it's immediately visible
    list.sort((a, b) {
      if (a.id == widget.initialPost.id) return -1;
      if (b.id == widget.initialPost.id) return 1;
      return 0;
    });
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appProvider);
    final notifier = ref.read(appProvider.notifier);
    final isMe = widget.initialPost.pid == state.me.id;
    final person = isMe ? null : personById(widget.initialPost.pid);
    final authorName = isMe
        ? state.me.name
        : (person?.name ?? widget.initialPost.authorName);
    final posts = _authorPosts(state);

    // Collect all media across the author's posts for the Instagram grid view
    final allMediaEntries = <(PostItem, PostMedia)>[];
    for (final post in posts) {
      for (final m in post.resolvedMedia) {
        allMediaEntries.add((post, m));
      }
    }

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            // Instagram-style top bar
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
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          authorName.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: AppColors.muted,
                          ),
                        ),
                        Text(
                          _gridMode ? 'Photos & Videos' : 'Posts',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppIconButton(
                    icon: _gridMode
                        ? Icons.view_agenda_outlined
                        : Icons.grid_view_rounded,
                    onTap: () => setState(() => _gridMode = !_gridMode),
                  ),
                ],
              ),
            ),

            Expanded(
              child: _gridMode
                  ? _buildMediaGrid(allMediaEntries)
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 32),
                      itemCount: posts.length,
                      itemBuilder: (context, index) {
                        final post = posts[index];
                        return _InstagramPostBlock(
                          post: post,
                          person: person,
                          isMe: isMe,
                          state: state,
                          isSaved: _saved.contains(post.id),
                          onToggleLike: () => notifier.toggleLike(post.id),
                          onToggleSave: () {
                            setState(() {
                              if (_saved.contains(post.id)) {
                                _saved.remove(post.id);
                              } else {
                                _saved.add(post.id);
                                notifier.showToast('Saved post');
                              }
                            });
                          },
                          onOpenComments: () => widget.onOpenComments(post),
                          onOpenPerson: () {
                            if (isMe) {
                              Navigator.of(context).pop();
                              notifier.setTab(3);
                            } else if (person != null) {
                              widget.onOpenPerson(person);
                            }
                          },
                          onCoffeeTap: () {
                            if (person == null) return;
                            if (state.accepted[person.id] == true) {
                              widget.onOpenChat(person);
                            } else {
                              widget.onAskPerson(person);
                            }
                          },
                          onShareTap: () => ShareHelper.sharePost(
                            post: post,
                            authorName: authorName,
                          ),
                          onDeleteTap: () async {
                            final deleted = await notifier.deletePost(post.id);
                            if (deleted && mounted) {
                              setState(() => _deleted.add(post.id));
                            }
                            if (deleted &&
                                context.mounted &&
                                posts.length == 1) {
                              Navigator.of(context).pop();
                            }
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMediaGrid(List<(PostItem, PostMedia)> entries) {
    if (entries.isEmpty) {
      return const Center(
        child: Text(
          'No photos or videos yet.',
          style: TextStyle(color: AppColors.muted, fontSize: 14.5),
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(2),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
      ),
      itemCount: entries.length,
      itemBuilder: (context, i) {
        final (post, media) = entries[i];
        return GestureDetector(
          onTap: () => setState(() => _gridMode = false),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _MediaThumbnail(media: media),
              if (media.type == PostMediaType.video)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
              if (post.resolvedMedia.length > 1 &&
                  media == post.resolvedMedia.first)
                Positioned(
                  top: 6,
                  left: 6,
                  child: Icon(
                    Icons.collections_rounded,
                    color: Colors.white.withValues(alpha: 0.9),
                    size: 16,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _InstagramPostBlock extends StatefulWidget {
  final PostItem post;
  final Person? person;
  final bool isMe;
  final AppState state;
  final bool isSaved;
  final VoidCallback onToggleLike;
  final VoidCallback onToggleSave;
  final VoidCallback onOpenComments;
  final VoidCallback onOpenPerson;
  final VoidCallback onCoffeeTap;
  final VoidCallback onShareTap;
  final VoidCallback onDeleteTap;

  const _InstagramPostBlock({
    required this.post,
    required this.person,
    required this.isMe,
    required this.state,
    required this.isSaved,
    required this.onToggleLike,
    required this.onToggleSave,
    required this.onOpenComments,
    required this.onOpenPerson,
    required this.onCoffeeTap,
    required this.onShareTap,
    required this.onDeleteTap,
  });

  @override
  State<_InstagramPostBlock> createState() => _InstagramPostBlockState();
}

class _InstagramPostBlockState extends State<_InstagramPostBlock> {
  final PageController _pageCtrl = PageController();
  int _pageIndex = 0;
  bool _showHeartOverlay = false;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _handleDoubleTap() {
    if (!(widget.state.liked[widget.post.id] ?? false)) {
      widget.onToggleLike();
    }
    setState(() => _showHeartOverlay = true);
    Future.delayed(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _showHeartOverlay = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final p = widget.person;
    final authorName = widget.isMe
        ? widget.state.me.name
        : (p?.name ?? post.authorName);
    final authorSub = widget.isMe
        ? widget.state.activeLocationName
        : '${p?.role ?? post.authorRole} · ${p == null ? '' : formatDist(p.dist)}';
    final media = post.resolvedMedia;
    final isLiked = widget.state.liked[post.id] ?? false;
    final likeCount = post.likes + (isLiked ? 1 : 0);
    final cmtCount = widget.state.comments[post.id]?.length ?? post.cm;
    final timeText = post.ts != null
        ? '${formatAgo(post.ts!)} ago'
        : '${post.t ?? ''} ago';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Author header
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
          child: Row(
            children: [
              GestureDetector(
                onTap: widget.onOpenPerson,
                child: PersonAvatar(
                  personId: post.pid,
                  size: 38,
                  me: widget.state.me,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: widget.onOpenPerson,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              authorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const VerifiedBadge(size: 14),
                        ],
                      ),
                      Text(
                        authorSub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (!widget.isMe && p != null)
                GestureDetector(
                  onTap: widget.onCoffeeTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.brandSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      widget.state.accepted[p.id] == true ? 'Chat' : 'Coffee',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.brandDeep,
                      ),
                    ),
                  ),
                ),
              if (widget.isMe)
                PopupMenuButton<String>(
                  tooltip: 'Post options',
                  icon: const Icon(Icons.more_horiz_rounded),
                  onSelected: (action) async {
                    if (action == 'share') {
                      widget.onShareTap();
                    } else {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Delete post?'),
                          content: const Text(
                            'This post will be removed for everyone.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext, false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext, true),
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      );
                      if (confirmed == true) widget.onDeleteTap();
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'share', child: Text('Share')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
            ],
          ),
        ),

        // Media carousel
        if (media.isNotEmpty)
          GestureDetector(
            onDoubleTap: _handleDoubleTap,
            child: AspectRatio(
              aspectRatio: 1.0,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PageView.builder(
                    controller: _pageCtrl,
                    itemCount: media.length,
                    onPageChanged: (i) => setState(() => _pageIndex = i),
                    itemBuilder: (_, i) => _MediaSlide(media: media[i]),
                  ),
                  if (media.length > 1)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${_pageIndex + 1}/${media.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  if (_showHeartOverlay)
                    const Icon(
                      Icons.favorite_rounded,
                      color: Colors.white,
                      size: 86,
                    ),
                ],
              ),
            ),
          ),

        // Action bar + dots
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: [
              GestureDetector(
                onTap: widget.onToggleLike,
                child: Icon(
                  isLiked
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: 26,
                  color: isLiked ? AppColors.pink : AppColors.ink,
                ),
              ),
              const SizedBox(width: 16),
              GestureDetector(
                onTap: widget.onOpenComments,
                child: const Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 24,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(width: 16),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onShareTap,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.ios_share_rounded,
                    size: 23,
                    color: AppColors.ink,
                  ),
                ),
              ),
              if (media.length > 1) ...[
                const Spacer(),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(media.length, (i) {
                    final active = i == _pageIndex;
                    return Container(
                      width: active ? 7 : 5,
                      height: active ? 7 : 5,
                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: active
                            ? AppColors.brand
                            : const Color(0xFFD5C8BA),
                      ),
                    );
                  }),
                ),
              ],
              const Spacer(),
              GestureDetector(
                onTap: widget.onToggleSave,
                child: Icon(
                  widget.isSaved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  size: 25,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),

        // Likes, caption, comments
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$likeCount likes',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (post.text.isNotEmpty) ...[
                const SizedBox(height: 4),
                RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: AppColors.ink,
                    ),
                    children: [
                      TextSpan(
                        text: '$authorName  ',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      TextSpan(text: post.text),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 6),
              GestureDetector(
                onTap: widget.onOpenComments,
                child: Text(
                  cmtCount > 0
                      ? 'View all $cmtCount comments'
                      : 'Add a comment…',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                timeText,
                style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.line),
      ],
    );
  }
}

class _MediaSlide extends StatefulWidget {
  final PostMedia media;

  const _MediaSlide({required this.media});

  @override
  State<_MediaSlide> createState() => _MediaSlideState();
}

class _MediaSlideState extends State<_MediaSlide> {
  VideoPlayerController? _videoCtrl;
  bool _playing = false;
  bool _muted = false;

  @override
  void initState() {
    super.initState();
    final m = widget.media;
    if (m.type == PostMediaType.video && m.filePath != null) {
      if (m.filePath!.startsWith('/uploads/') ||
          m.filePath!.startsWith('http')) {
        _videoCtrl =
            VideoPlayerController.networkUrl(
                Uri.parse(ApiClient.resolveMediaUrl(m.filePath!)),
              )
              ..initialize().then((_) {
                if (mounted) {
                  _videoCtrl?.setLooping(true);
                  _videoCtrl?.play();
                  setState(() => _playing = true);
                }
              });
      } else if (File(m.filePath!).existsSync()) {
        _videoCtrl = VideoPlayerController.file(File(m.filePath!))
          ..initialize().then((_) {
            if (mounted) {
              _videoCtrl?.setLooping(true);
              _videoCtrl?.play();
              setState(() => _playing = true);
            }
          });
      }
    }
  }

  @override
  void dispose() {
    _videoCtrl?.dispose();
    super.dispose();
  }

  void _togglePlay() {
    if (_videoCtrl != null && _videoCtrl!.value.isInitialized) {
      setState(() {
        if (_videoCtrl!.value.isPlaying) {
          _videoCtrl!.pause();
          _playing = false;
        } else {
          _videoCtrl!.play();
          _playing = true;
        }
      });
    } else {
      setState(() => _playing = !_playing);
    }
  }

  void _toggleMute() {
    setState(() => _muted = !_muted);
    _videoCtrl?.setVolume(_muted ? 0.0 : 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.media;

    if (m.type == PostMediaType.video) {
      return GestureDetector(
        onTap: _togglePlay,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_videoCtrl != null && _videoCtrl!.value.isInitialized)
              FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: _videoCtrl!.value.size.width,
                  height: _videoCtrl!.value.size.height,
                  child: VideoPlayer(_videoCtrl!),
                ),
              )
            else
              _MediaThumbnail(media: m),
            if (!_playing)
              Center(
                child: Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
              ),
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.videocam_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      m.durationLabel ?? (_playing ? 'Playing' : 'Video'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              bottom: 12,
              right: 12,
              child: GestureDetector(
                onTap: _toggleMute,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return _MediaThumbnail(media: m);
  }
}

class _MediaThumbnail extends StatelessWidget {
  final PostMedia media;

  const _MediaThumbnail({required this.media});

  @override
  Widget build(BuildContext context) {
    if (media.filePath != null) {
      if (media.filePath!.startsWith('/uploads/') ||
          media.filePath!.startsWith('http')) {
        return Image.network(
          ApiClient.resolveMediaUrl(media.filePath!),
          fit: BoxFit.cover,
          loadingBuilder: (_, child, progress) {
            if (progress == null) return child;
            return const ShimmerScope(
              child: ShimmerBox(
                width: double.infinity,
                height: double.infinity,
                borderRadius: 0,
              ),
            );
          },
        );
      }
      if (File(media.filePath!).existsSync()) {
        return Image.file(File(media.filePath!), fit: BoxFit.cover);
      }
    }
    if (media.assetPath != null) {
      return Image.asset(media.assetPath!, fit: BoxFit.cover);
    }
    return SceneIllustration(kind: media.scene ?? 'desk');
  }
}
