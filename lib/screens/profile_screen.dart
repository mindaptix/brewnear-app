import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/models.dart';
import '../services/share_helper.dart';
import '../services/social_links.dart';
import '../sheets/plan_sheet.dart';
import '../state/app_state.dart';
import '../sheets/safety_actions.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/illustrations.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  final Person person;
  final VoidCallback onAsk;
  final VoidCallback onOpenChat;
  final VoidCallback onOpenMap;

  const ProfileScreen({
    super.key,
    required this.person,
    required this.onAsk,
    required this.onOpenChat,
    required this.onOpenMap,
  });

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _loading = true;
  Person? _livePerson;
  int? _liveCommCount;
  int? _liveSharedCount;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final minDelay = Future<void>.delayed(const Duration(milliseconds: 420));
    final data = await ref
        .read(appProvider.notifier)
        .fetchUserProfile(widget.person.id);
    await minDelay;
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (data != null && data['person'] is Map<String, dynamic>) {
        _livePerson = Person.fromJson(data['person'] as Map<String, dynamic>);
        _liveCommCount = data['commCount'] as int?;
        _liveSharedCount = data['sharedCount'] as int?;
      }
    });
  }

  static const _socMeta = {
    'li': ['LinkedIn', Color(0xFF0A66C2), 'in'],
    'ig': ['Instagram', Color(0xFFD62976), 'IG'],
    'fb': ['Facebook', Color(0xFF1877F2), 'f'],
    'yt': ['YouTube', Color(0xFFE00000), '▶'],
  };

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return _buildSkeleton(context);
    }

    final state = ref.watch(appProvider);
    final p = _livePerson ?? widget.person;
    final acc = state.accepted[p.id] == true;
    final sentKind = state.sent[p.id];
    final locked = !acc;
    final sharedCount =
        _liveSharedCount ??
        state.communities
            .where((c) => c.mem.contains(p.id) && state.joined[c.id] == true)
            .length;
    final commCount =
        _liveCommCount ??
        state.communities.where((c) => c.mem.contains(p.id)).length;
    final sceneKey = ['sky', 'desk', 'cafe', 'stage', 'night'][p.b % 5];

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.only(bottom: 120),
            children: [
              // Cover header
              SizedBox(
                height: 230,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    SceneIllustration(kind: sceneKey),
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
                              Row(
                                children: [
                                  AppIconButton(
                                    icon: Icons.ios_share_rounded,
                                    backgroundColor: Colors.white.withValues(
                                      alpha: 0.85,
                                    ),
                                    onTap: () =>
                                        ShareHelper.shareProfile(person: p),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.85,
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: PopupMenuButton<String>(
                                      tooltip: 'Safety options',
                                      icon: const Icon(
                                        Icons.more_horiz_rounded,
                                      ),
                                      onSelected: (action) async {
                                        if (action == 'report') {
                                          await showReportDialog(
                                            context,
                                            ref,
                                            person: p,
                                          );
                                        } else if (await confirmBlock(
                                              context,
                                              ref,
                                              p,
                                            ) &&
                                            context.mounted) {
                                          Navigator.of(
                                            context,
                                          ).popUntil((route) => route.isFirst);
                                        }
                                      },
                                      itemBuilder: (_) => const [
                                        PopupMenuItem(
                                          value: 'report',
                                          child: Text('Report'),
                                        ),
                                        PopupMenuItem(
                                          value: 'block',
                                          child: Text('Block'),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Profile info
              Transform.translate(
                offset: const Offset(0, -56),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PersonAvatar(
                        personId: p.id,
                        size: 112,
                        me: state.me,
                        border: Border.all(color: AppColors.canvas, width: 5),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              p.name,
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.6,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (p.verified) const VerifiedBadge(size: 20),
                        ],
                      ),
                      const SizedBox(height: 2),
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.ink2,
                          ),
                          children: [
                            TextSpan(
                              text: p.role,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                              ),
                            ),
                            TextSpan(text: ' at ${p.co}'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (p.open)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.okBg,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                '● Open for coffee now',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ok,
                                ),
                              ),
                            ),
                          ...p.tags.map((t) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: AppColors.line),
                              ),
                              child: Text(
                                t,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            );
                          }),
                        ],
                      ),

                      // Dark distance card
                      Container(
                        margin: const EdgeInsets.only(top: 16),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.esp,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.location_on_outlined,
                                color: AppColors.brand,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  RichText(
                                    text: TextSpan(
                                      children: [
                                        TextSpan(
                                          text: formatDist(p.dist),
                                          style: const TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.brand,
                                          ),
                                        ),
                                        TextSpan(
                                          text: p.dist < 0 ? '' : '  from you',
                                          style: const TextStyle(
                                            fontSize: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    p.dist < 0
                                        ? 'Set your location to see how far'
                                        : 'About ${formatWalk(p.dist)}',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: Colors.white.withValues(
                                        alpha: 0.75,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: widget.onOpenMap,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text(
                                  'Map',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Socials grid
                      const SizedBox(height: 14),
                      GridView.count(
                        crossAxisCount: 4,
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 8,
                        childAspectRatio: 0.95,
                        children: _socMeta.entries.map((e) {
                          final linked = p.soc[e.key] == true;
                          final title = e.value[0] as String;
                          final color = e.value[1] as Color;
                          final badge = e.value[2] as String;
                          final url = socialUri(e.key, p.socialLinks[e.key]);

                          if (!linked) {
                            return Opacity(
                              opacity: 0.35,
                              child: _socTile(
                                const Color(0xFFCCCCCC),
                                badge,
                                const Text(
                                  'Not linked',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            );
                          }
                          if (p.socialLinks.isEmpty) {
                            return Opacity(
                              opacity: 0.5,
                              child: _socTile(
                                color,
                                badge,
                                const Icon(
                                  Icons.lock_outline_rounded,
                                  size: 13,
                                ),
                              ),
                            );
                          }
                          return GestureDetector(
                            onTap: url == null
                                ? () => ref
                                      .read(appProvider.notifier)
                                      .showToast('This link does not work')
                                : () => launchUrl(
                                    url,
                                    mode: LaunchMode.externalApplication,
                                  ),
                            child: _socTile(
                              color,
                              badge,
                              Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                      if (locked &&
                          p.socialLinks.isEmpty &&
                          p.soc.containsValue(true)) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.lock_outline_rounded,
                              size: 14,
                              color: AppColors.muted,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Social profiles unlock after ${p.firstName} accepts your coffee',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],

                      // Stats
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          _statBox('${p.coffees}', 'Coffees met'),
                          const SizedBox(width: 8),
                          _statBox('$commCount', 'Communities'),
                          const SizedBox(width: 8),
                          _statBox('$sharedCount', 'In common'),
                        ],
                      ),

                      // About
                      const SizedBox(height: 20),
                      const Text(
                        'About',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        p.bio,
                        style: const TextStyle(
                          fontSize: 14.5,
                          height: 1.55,
                          color: AppColors.ink2,
                        ),
                      ),

                      // Experience
                      const SizedBox(height: 18),
                      const Text(
                        'Experience',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (p.co.isNotEmpty)
                        _xpRow(
                          p.co[0],
                          AppColors.brand,
                          p.role,
                          '${p.co} · Current',
                        ),
                      ...p.past
                          .where((x) => x.title.isNotEmpty)
                          .map(
                            (x) => _xpRow(
                              x.title[0].toUpperCase(),
                              AppColors.muted,
                              x.title,
                              x.company,
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Sticky bottom CTA
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.canvas.withValues(alpha: 0),
                    AppColors.canvas,
                  ],
                  stops: const [0.0, 0.35],
                ),
              ),
              child: SafeArea(
                top: false,
                child: acc
                    ? Row(
                        children: [
                          Expanded(
                            child: BrewButton(
                              label: 'Message',
                              icon: Icons.chat_bubble_outline_rounded,
                              fullWidth: true,
                              onTap: widget.onOpenChat,
                            ),
                          ),
                          if (state.canAsk(p.id)) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: BrewButton(
                                label: 'Meet again',
                                icon: Icons.coffee_rounded,
                                variant: BrewButtonVariant.ghost,
                                fullWidth: true,
                                onTap: () => showAskSheet(context, p),
                              ),
                            ),
                          ],
                        ],
                      )
                    : sentKind != null
                    ? BrewButton(
                        label:
                            'Take back ${kindById(sentKind).label.toLowerCase()} request',
                        icon: Icons.undo_rounded,
                        variant: BrewButtonVariant.ghost,
                        fullWidth: true,
                        onTap: () => ref
                            .read(appProvider.notifier)
                            .withdrawRequest(p.id),
                      )
                    : BrewButton(
                        label: 'Ask for coffee',
                        icon: Icons.coffee_rounded,
                        fullWidth: true,
                        onTap: widget.onAsk,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _socTile(Color badgeColor, String badge, Widget bottom) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(
              badge,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 5),
          bottom,
        ],
      ),
    );
  }

  Widget _statBox(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _xpRow(String letter, Color bg, String title, String sub) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(
              letter,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  sub,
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
    );
  }

  Widget _buildSkeleton(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: ShimmerScope(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 40),
          children: [
            Stack(
              children: [
                const ShimmerBox(
                  width: double.infinity,
                  height: 230,
                  borderRadius: 0,
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        AppIconButton(
                          icon: Icons.chevron_left_rounded,
                          backgroundColor: Colors.white.withValues(alpha: 0.85),
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        const ShimmerBox(
                          width: 42,
                          height: 42,
                          borderRadius: 14,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Transform.translate(
              offset: const Offset(0, -56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: const BoxDecoration(
                        color: AppColors.canvas,
                        shape: BoxShape.circle,
                      ),
                      child: const ShimmerBox(
                        width: 102,
                        height: 102,
                        borderRadius: 51,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const ShimmerBox(width: 190, height: 26, borderRadius: 10),
                    const SizedBox(height: 8),
                    const ShimmerBox(width: 220, height: 15, borderRadius: 8),
                    const SizedBox(height: 14),
                    Row(
                      children: const [
                        ShimmerBox(width: 120, height: 28, borderRadius: 999),
                        SizedBox(width: 8),
                        ShimmerBox(width: 80, height: 28, borderRadius: 999),
                        SizedBox(width: 8),
                        ShimmerBox(width: 90, height: 28, borderRadius: 999),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const ShimmerBox(
                      width: double.infinity,
                      height: 74,
                      borderRadius: 20,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: List.generate(
                        4,
                        (i) => Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: i < 3 ? 8 : 0),
                            child: const ShimmerBox(
                              height: 76,
                              borderRadius: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: List.generate(
                        3,
                        (i) => Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: i < 2 ? 8 : 0),
                            child: const ShimmerBox(
                              height: 62,
                              borderRadius: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const ShimmerBox(width: 80, height: 18, borderRadius: 8),
                    const SizedBox(height: 10),
                    const ShimmerBox(
                      width: double.infinity,
                      height: 14,
                      borderRadius: 6,
                    ),
                    const SizedBox(height: 6),
                    const ShimmerBox(width: 260, height: 14, borderRadius: 6),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
