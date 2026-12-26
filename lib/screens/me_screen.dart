import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/legal_links.dart';
import '../state/app_state.dart';
import '../services/social_links.dart';
import '../sheets/account_dialogs.dart';
import '../sheets/safety_actions.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/illustrations.dart';

class MeScreen extends ConsumerWidget {
  final VoidCallback onOpenPrivacy;
  final VoidCallback onOpenSaved;

  const MeScreen({
    super.key,
    required this.onOpenPrivacy,
    required this.onOpenSaved,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appProvider);
    final notifier = ref.read(appProvider.notifier);
    final me = state.me;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Profile',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
              AppIconButton(
                icon: Icons.verified_user_outlined,
                onTap: onOpenPrivacy,
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              AppCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    PersonAvatar(personId: 'me', size: 92, me: me),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            me.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (me.emailVerified) const VerifiedBadge(size: 19),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${me.role} at ${me.co}',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.ok,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            state.activeLocationName,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (me.bio.trim().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        me.bio,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          height: 1.45,
                          color: AppColors.ink2,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _stat(
                          '${me.coffees > state.accepted.length ? me.coffees : state.accepted.length}',
                          'Coffees',
                        ),
                        const SizedBox(width: 8),
                        _stat('${state.joined.length}', 'Communities'),
                        const SizedBox(width: 8),
                        _stat(
                          '${state.userPosts.where((p) => p.pid == me.id).length}',
                          'Posts',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                child: Column(
                  children: [
                    _socialRow(
                      'in',
                      const Color(0xFF0A66C2),
                      const Color(0xFFE8F0FB),
                      'LinkedIn',
                      me.linkedin,
                      socialUri('li', me.linkedin),
                      notifier.openEditProfile,
                    ),
                    const Divider(height: 1, color: AppColors.line),
                    _socialRow(
                      'IG',
                      const Color(0xFFD62976),
                      const Color(0xFFFBE6F0),
                      'Instagram',
                      me.instagram,
                      socialUri('ig', me.instagram),
                      notifier.openEditProfile,
                    ),
                    const Divider(height: 1, color: AppColors.line),
                    _socialRow(
                      '▶',
                      const Color(0xFFE00000),
                      const Color(0xFFFDE5E5),
                      'YouTube',
                      me.youtube,
                      socialUri('yt', me.youtube),
                      notifier.openEditProfile,
                    ),
                    const Divider(height: 1, color: AppColors.line),
                    _socialRow(
                      'f',
                      const Color(0xFF1877F2),
                      const Color(0xFFE8F0FB),
                      'Facebook',
                      me.facebook,
                      socialUri('fb', me.facebook),
                      notifier.openEditProfile,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                child: Column(
                  children: [
                    _actionRow(
                      icon: Icons.person_outline_rounded,
                      iconColor: AppColors.brandDeep,
                      iconBg: AppColors.brandSoft,
                      title: 'Edit profile',
                      sub: 'Name, designation, skills, past jobs, social links',
                      onTap: notifier.openEditProfile,
                    ),
                    const Divider(height: 1, color: AppColors.line),
                    _actionRow(
                      icon: Icons.bookmark_border_rounded,
                      iconColor: AppColors.brandDeep,
                      iconBg: AppColors.brandSoft,
                      title: 'Saved posts',
                      sub: 'Posts you kept for later',
                      onTap: onOpenSaved,
                    ),
                    const Divider(height: 1, color: AppColors.line),
                    if (state.emailEnabled && !me.emailVerified) ...[
                      _actionRow(
                        icon: Icons.mark_email_read_outlined,
                        iconColor: AppColors.brandDeep,
                        iconBg: AppColors.brandSoft,
                        title: 'Verify your email',
                        sub: 'Get the verified badge',
                        onTap: () async {
                          if (await notifier.sendVerifyCode() &&
                              context.mounted) {
                            await showDialog<void>(
                              context: context,
                              builder: (_) => const VerifyEmailDialog(),
                            );
                          }
                        },
                      ),
                      const Divider(height: 1, color: AppColors.line),
                    ],
                    _actionRow(
                      icon: Icons.visibility_outlined,
                      iconColor: AppColors.ok,
                      iconBg: AppColors.okBg,
                      title: 'Privacy and visibility',
                      sub: state.visibleOnRadar
                          ? 'Visible on the radar'
                          : 'Hidden from the radar',
                      onTap: onOpenPrivacy,
                    ),
                    const Divider(height: 1, color: AppColors.line),
                    _actionRow(
                      icon: Icons.logout_rounded,
                      iconColor: const Color(0xFFDD3333),
                      iconBg: const Color(0xFFFDE5E5),
                      title: 'Sign out',
                      sub: 'Log out of your account on this device',
                      onTap: () => _confirmSignOut(context, notifier),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _confirmSignOut(BuildContext context, AppNotifier notifier) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.canvas,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Sign out?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'You will be logged out on this device and your session token will be revoked.',
          style: TextStyle(fontSize: 14, color: AppColors.ink2),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.muted),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              notifier.signOut();
            },
            child: const Text(
              'Sign out',
              style: TextStyle(
                color: Color(0xFFDD3333),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String v, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          children: [
            Text(
              v,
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

  Widget _socialRow(
    String badge,
    Color fg,
    Color bg,
    String title,
    String val,
    Uri? url,
    VoidCallback onEdit,
  ) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (url == null) {
          onEdit();
        } else {
          launchUrl(url, mode: LaunchMode.externalApplication);
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: Text(
                badge,
                style: TextStyle(color: fg, fontWeight: FontWeight.w800),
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
                    val.isEmpty ? 'Not linked' : val,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              val.isEmpty ? Icons.add_rounded : Icons.open_in_new_rounded,
              color: AppColors.muted,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionRow({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String sub,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: iconColor, size: 19),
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
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_rounded,
              color: AppColors.muted,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

class PrivacyScreen extends ConsumerWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appProvider);
    final notifier = ref.read(appProvider.notifier);
    return Scaffold(
      backgroundColor: AppColors.canvas,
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
                    'Privacy and visibility',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(width: 42),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      children: [
                        _toggleRow(
                          Icons.visibility_outlined,
                          AppColors.ok,
                          AppColors.okBg,
                          'Show me on the radar',
                          'People nearby can find you',
                          state.visibleOnRadar,
                          (_) => notifier.toggleVisibleOnRadar(),
                        ),
                        const Divider(height: 1, color: AppColors.line),
                        _toggleRow(
                          Icons.lock_outline_rounded,
                          AppColors.brandDeep,
                          AppColors.brandSoft,
                          'Socials only after coffee',
                          'Links unlock when you accept',
                          state.socShowOnlyAfterCoffee,
                          (_) => notifier.toggleSocShowOnlyAfterCoffee(),
                        ),
                        const Divider(height: 1, color: AppColors.line),
                        _infoRow(
                          Icons.apartment_rounded,
                          AppColors.walk,
                          AppColors.walkBg,
                          'Location precision',
                          'Your area to about 100 m · exact spot never saved',
                        ),
                      ],
                    ),
                  ),
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      children: [
                        _infoRow(
                          Icons.coffee_rounded,
                          AppColors.brandDeep,
                          AppColors.brandSoft,
                          'Who can ask me for coffee',
                          'Anyone who finds you on the radar, up to 1 km away',
                        ),
                        const Divider(height: 1, color: AppColors.line),
                        _toggleRow(
                          Icons.access_time_rounded,
                          AppColors.ok,
                          AppColors.okBg,
                          'Open for coffee',
                          'Shows others you are free to meet now',
                          state.me.openForCoffee,
                          (_) => notifier.toggleOpenForCoffee(),
                        ),
                      ],
                    ),
                  ),
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      children: [
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const BlockedPeopleScreen(),
                              ),
                            );
                          },
                          child: _infoRow(
                            Icons.verified_user_outlined,
                            const Color(0xFFDD3333),
                            const Color(0xFFFDE5E5),
                            'Blocked people',
                            'See and unblock',
                          ),
                        ),
                        const Divider(height: 1, color: AppColors.line),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => showReportDialog(context, ref),
                          child: _infoRow(
                            Icons.close_rounded,
                            const Color(0xFFDD3333),
                            const Color(0xFFFDE5E5),
                            'Report a problem',
                            'Tell us what went wrong',
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    child: Column(
                      children: [
                        for (final page in LegalPage.values)
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: page.open,
                            child: _infoRow(
                              Icons.description_outlined,
                              AppColors.brandDeep,
                              AppColors.brandSoft,
                              page.title,
                              'Opens in your browser',
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).pop();
                      notifier.resetAll();
                    },
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      child: _infoRow(
                        Icons.refresh_rounded,
                        AppColors.brandDeep,
                        AppColors.brandSoft,
                        'Start fresh',
                        'Sign out, clear saved data and see onboarding again',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (_) => const DeleteAccountDialog(),
                    ),
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      child: _infoRow(
                        Icons.delete_outline_rounded,
                        const Color(0xFFDD3333),
                        const Color(0xFFFDE5E5),
                        'Delete account',
                        'Remove your profile and all your data for good',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _toggleRow(
    IconData icon,
    Color ic,
    Color bg,
    String title,
    String sub,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: ic, size: 19),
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
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            activeTrackColor: AppColors.ok,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, Color ic, Color bg, String title, String sub) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: ic, size: 19),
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
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BlockedPeopleScreen extends ConsumerStatefulWidget {
  const BlockedPeopleScreen({super.key});

  @override
  ConsumerState<BlockedPeopleScreen> createState() =>
      _BlockedPeopleScreenState();
}

class _BlockedPeopleScreenState extends ConsumerState<BlockedPeopleScreen> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref.read(appProvider.notifier).loadBlocked();
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final blocked = ref.watch(appProvider).blocked;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.canvas,
        title: const Text(
          'Blocked people',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      body: _loading && blocked.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : blocked.isEmpty
          ? const Center(
              child: Text(
                'You have not blocked anyone.',
                style: TextStyle(color: AppColors.muted),
              ),
            )
          : ListView(
              children: [
                for (final person in blocked)
                  ListTile(
                    title: Text(person.name),
                    subtitle: Text(person.role),
                    trailing: TextButton(
                      onPressed: () => ref
                          .read(appProvider.notifier)
                          .unblockPerson(person.id),
                      child: const Text('Unblock'),
                    ),
                  ),
              ],
            ),
    );
  }
}
