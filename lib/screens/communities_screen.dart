import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../models/models.dart';
import '../sheets/community_sheet.dart';
import '../sheets/safety_actions.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/illustrations.dart';
import '../widgets/post_tile.dart';

/// How far the community is, or unknown without a location.
int communityDistance(Community c, AppState state) {
  if (c.dist != null) return c.dist!;
  final building = buildingByIndex(c.b);
  if (!state.hasLocation ||
      building.latitude == null ||
      building.longitude == null) {
    return unknownDistance;
  }
  return Geolocator.distanceBetween(
    state.latitude!,
    state.longitude!,
    building.latitude!,
    building.longitude!,
  ).round();
}

/// Members this person can see, for the small photos.
List<String> _shownMembers(Community c, AppState state, int count) => c.mem
    .where((id) => id == state.me.id || personById(id) != null)
    .take(count)
    .toList();

String _memberCount(Community c) =>
    c.n == 1 ? '1 member' : '${c.n} members';

class CommunitiesScreen extends ConsumerStatefulWidget {
  final ValueChanged<Community> onOpenCommunity;

  const CommunitiesScreen({super.key, required this.onOpenCommunity});

  @override
  ConsumerState<CommunitiesScreen> createState() => _CommunitiesScreenState();
}

class _CommunitiesScreenState extends ConsumerState<CommunitiesScreen> {
  bool _searching = false;
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appProvider);
    final notifier = ref.read(appProvider.notifier);
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? state.communities
        : state.communities.where((c) {
            final bName = c.place.toLowerCase();
            return c.name.toLowerCase().contains(q) ||
                c.about.toLowerCase().contains(q) ||
                bName.contains(q);
          }).toList();

    return Scaffold(
      backgroundColor: AppColors.canvas,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.brand,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Start one'),
        onPressed: () async {
          final community = await showCommunitySheet(context);
          if (community != null) widget.onOpenCommunity(community);
        },
      ),
      body: SafeArea(
        child: Column(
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
                    'Communities',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  AppIconButton(
                    icon: _searching
                        ? Icons.close_rounded
                        : Icons.search_rounded,
                    onTap: () {
                      setState(() {
                        _searching = !_searching;
                        if (!_searching) {
                          _searchCtrl.clear();
                          _query = '';
                        }
                      });
                    },
                  ),
                ],
              ),
            ),
            if (_searching)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: TextField(
                  controller: _searchCtrl,
                  autofocus: true,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Search communities or buildings…',
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: AppColors.muted,
                    ),
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: AppColors.line,
                        width: 1.5,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: AppColors.brand,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 96),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: Text(
                      state.hasLocation
                          ? 'Groups that meet near ${state.activeLocationName}.'
                          : 'Groups that meet near you.',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                  if (filtered.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 32,
                      ),
                      child: Center(
                        child: Text(
                          q.isNotEmpty
                              ? 'No communities match your search.'
                              : state.hasLocation
                              ? 'No communities within 5 km yet. Start the first one.'
                              : 'Set your location to see communities near you.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14.5,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    ),
                  ...filtered.map((c) {
                    final isJoined = state.joined[c.id] == true;
                    final dist = communityDistance(c, state);
                    return AppCard(
                      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            GestureDetector(
                              onTap: () => widget.onOpenCommunity(c),
                              child: SizedBox(
                                height: 96,
                                width: double.infinity,
                                child: SceneIllustration(kind: c.sc),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                14,
                                12,
                                14,
                                14,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  GestureDetector(
                                    onTap: () => widget.onOpenCommunity(c),
                                    child: Text(
                                      c.name,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  RichText(
                                    text: TextSpan(
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.muted,
                                      ),
                                      children: [
                                        if (c.place.isNotEmpty)
                                          TextSpan(text: '${c.place} · '),
                                        TextSpan(
                                          text: formatDist(dist),
                                          style: const TextStyle(
                                            color: AppColors.brandDeep,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        if (c.when.isNotEmpty)
                                          TextSpan(
                                            text:
                                                ' · ${c.when.split(' · ').first}',
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      _MemberStack(
                                        ids: _shownMembers(c, state, 4),
                                        size: 28,
                                        countText: _memberCount(c),
                                      ),
                                      BrewButton(
                                        label: isJoined ? 'Joined' : 'Join',
                                        variant: isJoined
                                            ? BrewButtonVariant.ghost
                                            : BrewButtonVariant.primary,
                                        small: true,
                                        onTap: () =>
                                            notifier.toggleJoinCommunity(c.id),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CommunityDetailScreen extends ConsumerStatefulWidget {
  final Community community;
  final ValueChanged<Person> onOpenPerson;
  final ValueChanged<PostItem> onOpenPost;
  final VoidCallback onCompose;

  const CommunityDetailScreen({
    super.key,
    required this.community,
    required this.onOpenPerson,
    required this.onOpenPost,
    required this.onCompose,
  });

  @override
  ConsumerState<CommunityDetailScreen> createState() =>
      _CommunityDetailScreenState();
}

class _CommunityDetailScreenState extends ConsumerState<CommunityDetailScreen> {
  List<Person>? _people;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadPeople);
  }

  Future<void> _loadPeople() async {
    final people = await ref
        .read(appProvider.notifier)
        .fetchCommunityPeople(widget.community.id);
    if (mounted && people != null) setState(() => _people = people);
  }

  Future<void> _delete() async {
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.canvas,
        title: const Text('Delete this community?'),
        content: const Text(
          'It is removed for all members. Posts stay on their authors’ profiles.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final deleted = await ref
        .read(appProvider.notifier)
        .deleteCommunity(widget.community.id);
    if (deleted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appProvider);
    final notifier = ref.read(appProvider.notifier);
    // The list keeps the member count up to date after joining.
    final c =
        state.communities
            .where((e) => e.id == widget.community.id)
            .firstOrNull ??
        widget.community;
    // A new or deleted post of this community reloads the list below.
    final postsKey = state.userPosts
        .where((p) => p.comm == c.id && !p.isUploading)
        .map((p) => p.id)
        .join(',');
    final isJoined = state.joined[c.id] == true;
    final dist = communityDistance(c, state);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          SizedBox(
            height: 220,
            child: Stack(
              fit: StackFit.expand,
              children: [
                SceneIllustration(kind: c.sc),
                SafeArea(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          AppIconButton(
                            icon: Icons.chevron_left_rounded,
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.85,
                            ),
                            onTap: () => Navigator.of(context).pop(),
                          ),
                          AppIconButton(
                            icon: c.mine
                                ? Icons.delete_outline_rounded
                                : Icons.flag_outlined,
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.85,
                            ),
                            onTap: c.mine
                                ? _delete
                                : () => showReportDialog(
                                    context,
                                    ref,
                                    communityId: c.id,
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.name,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 4),
                RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.muted,
                    ),
                    children: [
                      if (c.place.isNotEmpty) TextSpan(text: '${c.place} · '),
                      TextSpan(
                        text: formatAway(dist),
                        style: const TextStyle(
                          color: AppColors.brandDeep,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  c.about,
                  style: const TextStyle(
                    fontSize: 14.5,
                    height: 1.55,
                    color: AppColors.ink2,
                  ),
                ),
                if (c.when.isNotEmpty)
                  AppCard(
                    margin: const EdgeInsets.only(top: 14),
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.brandSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.calendar_today_rounded,
                            color: AppColors.brandDeep,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Next meetup',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                c.when,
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
                  ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _MemberStack(
                      ids: _shownMembers(c, state, 6),
                      size: 32,
                      countText: _memberCount(c),
                    ),
                    BrewButton(
                      label: isJoined ? 'Joined' : 'Join',
                      variant: isJoined
                          ? BrewButtonVariant.ghost
                          : BrewButtonVariant.primary,
                      small: true,
                      onTap: () => notifier.toggleJoinCommunity(c.id),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Posts',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (isJoined)
                      TextButton.icon(
                        onPressed: widget.onCompose,
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Write a post'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                PostList(
                  key: ValueKey(postsKey),
                  load: (before) =>
                      notifier.fetchPosts(communityId: c.id, before: before),
                  me: state.me,
                  onOpenPost: widget.onOpenPost,
                  emptyText: isJoined
                      ? 'No posts yet. Write the first one.'
                      : 'No posts yet. Join to write the first one.',
                ),
                const SizedBox(height: 20),
                const Text(
                  'Members',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                if (_people?.isEmpty ?? false)
                  const Text(
                    'No other members to show yet.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                ...(_people ?? const <Person>[]).map((p) {
                  return GestureDetector(
                    onTap: () => widget.onOpenPerson(p),
                    child: AppCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          PersonAvatar(personId: p.id, size: 46, me: state.me),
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
                                  '${p.role}, ${p.co}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            formatDist(p.dist),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppColors.brandDeep,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberStack extends StatelessWidget {
  final List<String> ids;
  final double size;
  final String countText;

  const _MemberStack({
    required this.ids,
    required this.size,
    required this.countText,
  });

  @override
  Widget build(BuildContext context) {
    final overlap = 8.0;
    final stackW = ids.isEmpty
        ? 0.0
        : size + (ids.length - 1) * (size - overlap);
    return Row(
      children: [
        SizedBox(
          width: stackW,
          height: size,
          child: Stack(
            children: List.generate(ids.length, (i) {
              return Positioned(
                left: i * (size - overlap),
                child: PersonAvatar(
                  personId: ids[i],
                  size: size,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              );
            }),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          countText,
          style: const TextStyle(
            fontSize: 12.5,
            color: AppColors.muted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
