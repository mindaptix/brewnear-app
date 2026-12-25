import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/illustrations.dart';

class MatchScreen extends ConsumerStatefulWidget {
  final Person person;
  final VoidCallback onOpenChat;

  const MatchScreen({
    super.key,
    required this.person,
    required this.onOpenChat,
  });

  @override
  ConsumerState<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends ConsumerState<MatchScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _confettiCtrl;

  @override
  void initState() {
    super.initState();
    _confettiCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _confettiCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appProvider);
    final p = widget.person;
    final kindId = state.matchKind.isNotEmpty ? state.matchKind[0] : 'coffee';
    final slot = state.matchKind.length > 1 ? state.matchKind[1] : '';
    final k = kindById(kindId);

    return Scaffold(
      backgroundColor: AppColors.esp,
      body: Stack(
        children: [
          // Falling confetti
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _confettiCtrl,
                builder: (_, _) {
                  return CustomPaint(
                    painter: _ConfettiPainter(progress: _confettiCtrl.value),
                  );
                },
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 46),
                // Overlapping avatars + cup badge
                SizedBox(
                  height: 128,
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PersonAvatar(
                            personId: 'me',
                            size: 110,
                            me: state.me,
                            border: Border.all(color: AppColors.esp, width: 5),
                          ),
                          Transform.translate(
                            offset: const Offset(-22, 0),
                            child: PersonAvatar(
                              personId: p.id,
                              size: 110,
                              me: state.me,
                              border: Border.all(
                                color: AppColors.esp,
                                width: 5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Positioned(
                        bottom: -10,
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: AppColors.brand,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.esp, width: 5),
                          ),
                          child: Icon(k.icon, color: Colors.white, size: 22),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 36),
                Text(
                  "It's a ${k.label.toLowerCase()}!",
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.2,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 30),
                  child: Text(
                    'You and ${p.firstName} both said yes. Chat is open and your plan is saved.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.5,
                      color: Colors.white.withValues(alpha: 0.78),
                    ),
                  ),
                ),

                // Plan ticket card
                Container(
                  margin: const EdgeInsets.fromLTRB(20, 26, 20, 0),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    children: [
                      _ticketRow(Icons.access_time_rounded, 'When', slot),
                      Divider(
                        height: 1,
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                      if ((state.planPlaces[p.id] ?? '').isNotEmpty)
                        _ticketRow(
                          Icons.location_on_outlined,
                          'Where',
                          state.planPlaces[p.id]!,
                        ),
                    ],
                  ),
                ),

                const Spacer(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: Column(
                    children: [
                      BrewButton(
                        label: 'Open chat',
                        icon: Icons.chat_bubble_outline_rounded,
                        fullWidth: true,
                        onTap: widget.onOpenChat,
                      ),
                      const SizedBox(height: 10),
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          height: 52,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.09),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'Back to requests',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ticketRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.brand, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final double progress;
  _ConfettiPainter({required this.progress});

  static const _colors = [
    AppColors.brand,
    Color(0xFFFAF6F0),
    Color(0xFFF6B985),
    AppColors.ok,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < 18; i++) {
      final delay = (i % 6) * 0.14;
      final t = (progress + delay) % 1.0;
      final x = ((i * 53) % 100) / 100.0 * size.width;
      final y = -30 + t * (size.height + 60);
      final angle = t * math.pi * 3;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-4, -7, 8, 14),
          const Radius.circular(2),
        ),
        Paint()..color = _colors[i % _colors.length],
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
