import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../services/share_helper.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/post_safety_menu.dart';
import '../widgets/common_widgets.dart';
import '../widgets/illustrations.dart';

class HomeScreen extends ConsumerWidget {
  final ValueChanged<Person> onOpenPerson;
  final ValueChanged<Person> onAskPerson;
  final ValueChanged<Person> onOpenChat;
  final ValueChanged<Community> onOpenCommunity;
  final VoidCallback onOpenCommunities;
  final VoidCallback onOpenComposer;
  final ValueChanged<PostItem> onOpenComments;
  final ValueChanged<PostItem> onOpenPost;
  final VoidCallback onOpenLocation;

  const HomeScreen({
    super.key,
    required this.onOpenPerson,
    required this.onAskPerson,
    required this.onOpenChat,
    required this.onOpenCommunity,
    required this.onOpenCommunities,
    required this.onOpenComposer,
    required this.onOpenComments,
    required this.onOpenPost,
    required this.onOpenLocation,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appProvider);
    final notifier = ref.read(appProvider.notifier);

    if (state.showHomeSkeleton || state.isRefreshingFeed) {
      return _buildSkeleton();
    }

    final near = [...state.nearbyPeople]
      ..sort((a, b) => a.dist.compareTo(b.dist));
    final openNow = near.where((p) => p.open).take(4).toList();
    final posts = state.allPosts;

    return RefreshIndicator(
      color: AppColors.brand,
      onRefresh: notifier.refreshFeed,
      child: NotificationListener<ScrollEndNotification>(
        onNotification: (scroll) {
          if (scroll.metrics.axis == Axis.vertical &&
              scroll.metrics.extentAfter < 600) {
            notifier.loadMorePosts();
          }
          return false;
        },
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            // Location header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: onOpenLocation,
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.location_on_rounded,
                              color: AppColors.brandDeep,
                              size: 26,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'YOUR LOCATION',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.muted,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          state.hasLocation
                                              ? state.activeLocationName
                                              : 'Set your location',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      const Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 21,
                                        color: AppColors.brandDeep,
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '${greetingText()}, ${state.me.firstName} · ${state.nearbyPeople.length} nearby',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  AppIconButton(
                    icon: Icons.people_outline_rounded,
                    onTap: onOpenCommunities,
                  ),
                  const SizedBox(width: 10),
                  AppIconButton(
                    icon: Icons.notifications_none_rounded,
                    showDot: state.pendingReceivedCount > 0,
                    onTap: () => notifier.setTab(2),
                  ),
                ],
              ),
            ),

            // Stories row
            if (near.isNotEmpty)
              SizedBox(
                height: 124,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                  scrollDirection: Axis.horizontal,
                  itemCount: near.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (_, i) {
                    final p = near[i];
                    return GestureDetector(
                      onTap: () => onOpenPerson(p),
                      child: SizedBox(
                        width: 64,
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: SweepGradient(
                                  colors: [
                                    AppColors.brand,
                                    Color(0xFFF4B27A),
                                    AppColors.brand,
                                  ],
                                ),
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(2.5),
                                decoration: const BoxDecoration(
                                  color: AppColors.canvas,
                                  shape: BoxShape.circle,
                                ),
                                child: PersonAvatar(
                                  personId: p.id,
                                  size: 52,
                                  me: state.me,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              p.firstName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              formatDist(p.dist),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.muted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

            // Sky category pills
            SizedBox(
              height: 98,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                scrollDirection: Axis.horizontal,
                children: [
                  _catBtn(
                    'All',
                    Icons.people_outline_rounded,
                    AppColors.brand,
                    () {
                      notifier.setRoleFilter('All');
                      notifier.setTab(1);
                    },
                  ),
                  _catBtn(
                    'Open now',
                    Icons.coffee_rounded,
                    AppColors.amber,
                    () {
                      notifier.setRoleFilter('Open now');
                      notifier.setTab(1);
                    },
                  ),
                  _catBtn(
                    'Founders',
                    Icons.auto_awesome_rounded,
                    AppColors.violet,
                    () {
                      notifier.setRoleFilter('Founders');
                      notifier.setTab(1);
                    },
                  ),
                  _catBtn(
                    'Groups',
                    Icons.groups_outlined,
                    AppColors.red,
                    onOpenCommunities,
                  ),
                ],
              ),
            ),

            // Open for coffee now section
            if (openNow.isEmpty && state.offline)
              const SizedBox(height: 14)
            else if (openNow.isEmpty)
              AppCard(
                margin: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.hasLocation
                          ? 'No one is open for coffee within ${state.nearbyRadiusMeters} m right now.'
                          : 'Set your location to see people around you.',
                      style: const TextStyle(color: AppColors.ink2),
                    ),
                    const SizedBox(height: 12),
                    BrewButton(
                      label: state.hasLocation
                          ? 'Search wider'
                          : 'Set location',
                      small: true,
                      onTap: state.hasLocation
                          ? () {
                              notifier.setNearbyRadius(1000);
                              notifier.setTab(1);
                            }
                          : onOpenLocation,
                    ),
                  ],
                ),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Open for coffee now',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => notifier.setTab(1),
                      child: const Text(
                        'See map',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandDeep,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(
                height: 304,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                  scrollDirection: Axis.horizontal,
                  itemCount: openNow.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, i) {
                    final p = openNow[i];
                    return GestureDetector(
                      onTap: () => onOpenPerson(p),
                      child: Container(
                        width: 250,
                        height: 300,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.cardShadow,
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (p.photoUrl.isNotEmpty)
                                Image.network(
                                  ApiClient.resolveMediaUrl(p.photoUrl),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => SceneIllustration(
                                    kind: [
                                      'night',
                                      'sky',
                                      'cafe',
                                      'desk',
                                    ][i % 4],
                                  ),
                                )
                              else if (p.hasPhotoAsset)
                                Image.asset(
                                  'assets/photos/${p.id}.jpg',
                                  fit: BoxFit.cover,
                                )
                              else
                                SceneIllustration(
                                  kind: ['night', 'sky', 'cafe', 'desk'][i % 4],
                                ),
                              // Coffee ask button
                              Positioned(
                                top: 10,
                                right: 10,
                                child: GestureDetector(
                                  onTap: () => onAskPerson(p),
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: const BoxDecoration(
                                      color: AppColors.brand,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.coffee_rounded,
                                      color: Colors.white,
                                      size: 19,
                                    ),
                                  ),
                                ),
                              ),
                              // Glassmorphic bottom overlay
                              Positioned(
                                left: 10,
                                right: 10,
                                bottom: 10,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(18),
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(
                                      sigmaX: 12,
                                      sigmaY: 12,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.22,
                                        ),
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(
                                          color: Colors.white.withValues(
                                            alpha: 0.25,
                                          ),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  p.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 17,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 5),
                                              if (p.verified)
                                                const VerifiedBadge(size: 16),
                                            ],
                                          ),
                                          Text(
                                            '${p.role}, ${p.co}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: Colors.white.withValues(
                                                alpha: 0.88,
                                              ),
                                              fontSize: 12.5,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            formatAway(p.dist),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFFFFC79A),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],

            // Composer trigger card
            GestureDetector(
              onTap: onOpenComposer,
              child: AppCard(
                margin: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                child: Row(
                  children: [
                    PersonAvatar(personId: 'me', size: 38, me: state.me),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Share a win from work today',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.canvas,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: const Icon(
                        Icons.image_outlined,
                        size: 19,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Feed posts
            if (posts.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    'No posts within 1 km or in your communities yet.',
                  ),
                ),
              ),
            ...posts.map(
              (post) => _buildPostCard(context, post, state, notifier),
            ),
            if (state.postsNext != null)
              TextButton(
                onPressed: state.loadingMorePosts
                    ? null
                    : notifier.loadMorePosts,
                child: Text(
                  state.loadingMorePosts ? 'Loading…' : 'Show older posts',
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _catBtn(String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 64,
        margin: const EdgeInsets.only(right: 12),
        child: Column(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.ink2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPostCard(
    BuildContext context,
    PostItem f,
    AppState state,
    AppNotifier notifier,
  ) {
    final isMe = f.pid == state.me.id;
    final p = isMe ? null : personById(f.pid);
    final authorName = isMe ? state.me.name : (p?.name ?? f.authorName);
    final authorRole = isMe ? state.me.role : (p?.role ?? f.authorRole);
    final distText = isMe ? 'You' : (p == null ? '' : formatDist(p.dist));
    final timeText = f.ts != null ? formatAgo(f.ts!) : (f.t ?? '');
    final isLiked = state.liked[f.id] ?? false;
    final cmtCount = state.comments[f.id]?.length ?? f.cm;
    final comm = f.comm != null
        ? state.communities.where((c) => c.id == f.comm).firstOrNull
        : null;

    return AppCard(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () {
                    if (isMe) {
                      notifier.setTab(3);
                    } else if (p != null) {
                      onOpenPerson(p);
                    }
                  },
                  child: PersonAvatar(personId: f.pid, size: 42, me: state.me),
                ),
                const SizedBox(width: 10),
                Expanded(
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
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          if (isMe ? state.me.emailVerified : f.authorVerified)
                            const VerifiedBadge(size: 15),
                        ],
                      ),
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                          children: [
                            TextSpan(
                              text: distText.isEmpty
                                  ? authorRole
                                  : '$authorRole · ',
                            ),
                            TextSpan(
                              text: distText,
                              style: const TextStyle(
                                color: AppColors.brandDeep,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            TextSpan(text: ' · $timeText'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (comm != null)
                  GestureDetector(
                    onTap: () => onOpenCommunity(comm),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.brandSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        comm.name.split(' ').take(2).join(' '),
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.brandDeep,
                        ),
                      ),
                    ),
                  ),
                if (isMe)
                  PopupMenuButton<String>(
                    tooltip: 'Post options',
                    icon: const Icon(Icons.more_horiz_rounded),
                    onSelected: (action) async {
                      if (action == 'share') {
                        ShareHelper.sharePost(post: f, authorName: authorName);
                      } else if (action == 'delete') {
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
                        if (confirmed == true) await notifier.deletePost(f.id);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'share', child: Text('Share')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                if (!isMe) PostSafetyMenu(post: f, person: p),
              ],
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onOpenPost(f),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (f.text.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                    child: Text(
                      f.text,
                      style: const TextStyle(fontSize: 14.5, height: 1.5),
                    ),
                  ),
                if (f.resolvedMedia.isNotEmpty)
                  _FeedMediaCarousel(media: f.resolvedMedia),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: _postAction(
                    icon: isLiked
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    label: '${f.likes + (isLiked ? 1 : 0)}',
                    color: isLiked ? AppColors.pink : AppColors.ink2,
                    onTap: () => notifier.toggleLike(f.id),
                  ),
                ),
                Expanded(
                  child: _postAction(
                    icon: Icons.chat_bubble_outline_rounded,
                    label: '$cmtCount',
                    color: AppColors.ink2,
                    onTap: () => onOpenComments(f),
                  ),
                ),
                Expanded(
                  child: isMe
                      ? _postAction(
                          icon: Icons.ios_share_rounded,
                          label: 'Share',
                          color: AppColors.ink2,
                          onTap: () => ShareHelper.sharePost(
                            post: f,
                            authorName: authorName,
                          ),
                        )
                      : _postAction(
                          icon: Icons.coffee_rounded,
                          label: 'Coffee',
                          color: AppColors.ink2,
                          onTap: () {
                            if (p != null) {
                              if (state.accepted[p.id] == true) {
                                onOpenChat(p);
                              } else {
                                onAskPerson(p);
                              }
                            }
                          },
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _postAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: 42,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 19, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSkeleton() {
    return ShimmerScope(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              const ShimmerBox(width: 46, height: 46, borderRadius: 23),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  ShimmerBox(width: 90, height: 11, borderRadius: 6),
                  SizedBox(height: 7),
                  ShimmerBox(width: 140, height: 16, borderRadius: 8),
                ],
              ),
              const Spacer(),
              const ShimmerBox(width: 42, height: 42, borderRadius: 14),
              const SizedBox(width: 10),
              const ShimmerBox(width: 42, height: 42, borderRadius: 14),
            ],
          ),
          const SizedBox(height: 12),
          const Align(
            alignment: Alignment.centerLeft,
            child: ShimmerBox(width: 210, height: 28, borderRadius: 999),
          ),
          const SizedBox(height: 16),
          Row(
            children: List.generate(
              4,
              (_) => const Padding(
                padding: EdgeInsets.only(right: 14),
                child: Column(
                  children: [
                    ShimmerBox(width: 64, height: 64, borderRadius: 32),
                    SizedBox(height: 6),
                    ShimmerBox(width: 48, height: 10, borderRadius: 5),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: List.generate(
              4,
              (_) => const Padding(
                padding: EdgeInsets.only(right: 12),
                child: ShimmerBox(width: 56, height: 56, borderRadius: 18),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: const [
              ShimmerBox(width: 240, height: 290, borderRadius: 28),
              SizedBox(width: 12),
              Expanded(child: ShimmerBox(height: 290, borderRadius: 28)),
            ],
          ),
          const SizedBox(height: 18),
          const ShimmerBox(
            width: double.infinity,
            height: 58,
            borderRadius: 20,
          ),
          const SizedBox(height: 14),
          const ShimmerBox(
            width: double.infinity,
            height: 200,
            borderRadius: 22,
          ),
        ],
      ),
    );
  }
}

class _FeedMediaCarousel extends StatefulWidget {
  final List<PostMedia> media;
  const _FeedMediaCarousel({required this.media});

  @override
  State<_FeedMediaCarousel> createState() => _FeedMediaCarouselState();
}

class _FeedMediaCarouselState extends State<_FeedMediaCarousel> {
  int page = 0;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1,
    child: Stack(
      children: [
        PageView.builder(
          itemCount: widget.media.length,
          onPageChanged: (index) => setState(() => page = index),
          itemBuilder: (context, index) {
            final media = widget.media[index];
            final path = media.filePath;
            if (media.assetPath != null && media.assetPath!.isNotEmpty) {
              return Image.asset(
                media.assetPath!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const Center(child: Icon(Icons.broken_image_outlined)),
              );
            }
            if (media.type == PostMediaType.scene || path == null) {
              return SceneIllustration(kind: media.scene ?? 'desk');
            }
            if (media.type == PostMediaType.video) {
              return const ColoredBox(
                color: Colors.black87,
                child: Center(
                  child: Icon(
                    Icons.play_circle_outline,
                    color: Colors.white,
                    size: 52,
                  ),
                ),
              );
            }
            final url = ApiClient.resolveMediaUrl(path);
            if (url.startsWith('http')) {
              return Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const Center(child: Icon(Icons.broken_image_outlined)),
              );
            }
            return Image.file(
              File(path),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const Center(child: Icon(Icons.broken_image_outlined)),
            );
          },
        ),
        if (widget.media.length > 1)
          Positioned(
            right: 12,
            top: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                '${page + 1}/${widget.media.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
