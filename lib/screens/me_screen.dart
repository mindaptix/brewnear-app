import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/illustrations.dart';

class MeScreen extends ConsumerWidget {
  final VoidCallback onOpenPrivacy;

  const MeScreen({
    super.key,
    required this.onOpenPrivacy,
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
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.6),
              ),
              AppIconButton(icon: Icons.verified_user_outlined, onTap: onOpenPrivacy),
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
                        Text(me.name, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800)),
                        const SizedBox(width: 6),
                        const VerifiedBadge(size: 19),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text('${me.role} at ${me.co}', style: const TextStyle(fontSize: 14, color: AppColors.muted)),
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
                            decoration: const BoxDecoration(color: AppColors.ok, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            state.currentLocationName ?? '${buildingByIndex(me.buildingIndex).name}, floor 8',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    if (me.bio.trim().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        me.bio,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13.5, height: 1.45, color: AppColors.ink2),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _stat('${11 + state.accepted.length}', 'Coffees'),
                        const SizedBox(width: 8),
                        _stat('${state.joined.length}', 'Communities'),
                        const SizedBox(width: 8),
                        _stat('${4 + state.userPosts.length}', 'Posts'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: Column(
                  children: [
                    _socialRow(
                      'in',
                      const Color(0xFF0A66C2),
                      const Color(0xFFE8F0FB),
                      'LinkedIn',
                      me.linkedin,
                      'https://www.linkedin.com/in/${me.linkedin}',
                      notifier.openEditProfile,
                    ),
                    const Divider(height: 1, color: AppColors.line),
                    _socialRow(
                      'IG',
                      const Color(0xFFD62976),
                      const Color(0xFFFBE6F0),
                      'Instagram',
                      me.instagram,
                      'https://www.instagram.com/${me.instagram}',
                      notifier.openEditProfile,
                    ),
                    const Divider(height: 1, color: AppColors.line),
                    _socialRow(
                      '▶',
                      const Color(0xFFE00000),
                      const Color(0xFFFDE5E5),
                      'YouTube',
                      me.youtube,
                      'https://www.youtube.com/${me.youtube}',
                      notifier.openEditProfile,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: Column(
                  children: [
                    _actionRow(
                      icon: Icons.person_outline_rounded,
                      iconColor: AppColors.brandDeep,
                      iconBg: AppColors.brandSoft,
                      title: 'Edit profile',
                      sub: 'Name, designation, building, socials',
                      onTap: notifier.openEditProfile,
                    ),
                    const Divider(height: 1, color: AppColors.line),
                    _actionRow(
                      icon: Icons.visibility_outlined,
                      iconColor: AppColors.ok,
                      iconBg: AppColors.okBg,
                      title: 'Privacy and visibility',
                      sub: state.visibleOnRadar ? 'Visible on the radar' : 'Hidden from the radar',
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
        title: const Text('Sign out?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: const Text(
          'You will be logged out on this device and your session token will be revoked.',
          style: TextStyle(fontSize: 14, color: AppColors.ink2),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel', style: TextStyle(color: AppColors.muted)),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              notifier.signOut();
            },
            child: const Text(
              'Sign out',
              style: TextStyle(color: Color(0xFFDD3333), fontWeight: FontWeight.w800),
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
            Text(v, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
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
    String url,
    VoidCallback onEdit,
  ) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (val.isEmpty) {
          onEdit();
        } else {
          launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(11)),
              alignment: Alignment.center,
              child: Text(badge, style: TextStyle(color: fg, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                  Text(val.isEmpty ? 'Not linked' : val, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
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
              decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(11)),
              child: Icon(icon, color: iconColor, size: 19),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                  Text(sub, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_rounded, color: AppColors.muted, size: 18),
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
                  AppIconButton(icon: Icons.chevron_left_rounded, onTap: () => Navigator.of(context).pop()),
                  const Text('Privacy and visibility', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 42),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  AppCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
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
                          'Building only · exact spot never shared',
                        ),
                      ],
                    ),
                  ),
                  AppCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      children: [
                        _infoRow(
                          Icons.coffee_rounded,
                          AppColors.brandDeep,
                          AppColors.brandSoft,
                          'Who can ask me for coffee',
                          'Verified professionals within 1 km',
                        ),
                        const Divider(height: 1, color: AppColors.line),
                        _infoRow(
                          Icons.access_time_rounded,
                          AppColors.ink2,
                          const Color(0xFFEFE6DC),
                          'Coffee hours',
                          'Weekdays, 11 AM to 7 PM',
                        ),
                      ],
                    ),
                  ),
                  AppCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      children: [
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => notifier.showToast('No blocked people'),
                          child: _infoRow(
                            Icons.verified_user_outlined,
                            const Color(0xFFDD3333),
                            const Color(0xFFFDE5E5),
                            'Blocked people',
                            'None',
                          ),
                        ),
                        const Divider(height: 1, color: AppColors.line),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _showReportDialog(context, notifier),
                          child: _infoRow(
                            Icons.close_rounded,
                            const Color(0xFFDD3333),
                            const Color(0xFFFDE5E5),
                            'Report a problem',
                            'We review every report within 24 hours',
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).pop();
                      notifier.resetAll();
                    },
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      child: _infoRow(
                        Icons.refresh_rounded,
                        AppColors.brandDeep,
                        AppColors.brandSoft,
                        'Start fresh',
                        'Clear saved data and see onboarding again',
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
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(11)),
            child: Icon(icon, color: ic, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                Text(sub, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ],
            ),
          ),
          Switch.adaptive(value: value, activeTrackColor: AppColors.ok, onChanged: onChanged),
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
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(11)),
            child: Icon(icon, color: ic, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                Text(sub, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showReportDialog(BuildContext context, AppNotifier notifier) {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.canvas,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Report a problem', style: TextStyle(fontWeight: FontWeight.w800)),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Tell us what went wrong…',
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel', style: TextStyle(color: AppColors.muted)),
          ),
          TextButton(
            onPressed: () {
              final text = ctrl.text.trim();
              Navigator.of(ctx).pop();
              if (text.isNotEmpty) {
                notifier.submitReport(text);
              }
            },
            child: const Text('Send', style: TextStyle(color: AppColors.brandDeep, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    ).then((_) => ctrl.dispose());
  }
}
