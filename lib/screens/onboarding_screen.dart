import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/illustrations.dart';

class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appProvider);
    final notifier = ref.read(appProvider.notifier);
    final slide = state.obSlide;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.esp,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.coffee_rounded,
                      color: AppColors.brand,
                      size: 19,
                    ),
                  ),
                  GestureDetector(
                    onTap: notifier.skipToSetup,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      child: Text(
                        'Skip',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.muted,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: notifier.openSignIn,
                    child: const Text('Sign in'),
                  ),
                ],
              ),
            ),

            // Illustration Card
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  child: _buildIllustration(slide, state.me),
                ),
              ),
            ),

            // Title & Description
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 10),
              child: Text(
                switch (slide) {
                  0 => 'See who works\naround you',
                  1 => 'Ask for a coffee,\nnot a follow',
                  _ => 'Chat only after\nthey say yes',
                },
                style: const TextStyle(
                  fontSize: 32,
                  height: 1.06,
                  letterSpacing: -1.0,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Text(
                switch (slide) {
                  0 => 'Founders, engineers, designers and sales heads in the towers next to yours, with how far they are.',
                  1 => 'No friend requests. Pick coffee, chai, lunch or a short walk, and a time that works.',
                  _ => 'When they accept, chat opens with your plan pinned on top. Declines are silent, so nobody feels awkward.',
                },
                style: const TextStyle(
                  fontSize: 15.5,
                  height: 1.5,
                  color: AppColors.ink2,
                ),
              ),
            ),

            // Footer dots + Next button
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 26),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: List.generate(3, (i) {
                      final active = i == slide;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.only(right: 6),
                        width: active ? 26 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.brand
                              : const Color(0xFFE4D8CC),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      );
                    }),
                  ),
                  BrewButton(
                    label: slide == 2 ? 'Get started' : 'Next',
                    icon: Icons.arrow_forward_rounded,
                    iconAfter: true,
                    onTap: notifier.nextOnboarding,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIllustration(int slide, UserProfile me) {
    if (slide == 0) {
      return Container(
        key: const ValueKey('ob0'),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFCEBDC), Color(0xFFF7D3B3)],
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: LayoutBuilder(
            builder: (context, c) {
              return Stack(
                children: [
                  Positioned(
                    left: -50,
                    top: -40,
                    child: Container(
                      width: 220,
                      height: 220,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF6B985).withValues(alpha: 0.6),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: CustomPaint(painter: _ObRadarPainter()),
                    ),
                  ),
                  _obPin(c, 0.30, 0.24, 60),
                  _obPin(c, 0.72, 0.38, 54),
                  _obPin(c, 0.24, 0.64, 50),
                  _obPin(c, 0.74, 0.72, 46),
                ],
              );
            },
          ),
        ),
      );
    }

    if (slide == 1) {
      return Container(
        key: const ValueKey('ob1'),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2B1D16), Color(0xFF5A3526)],
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: Stack(
            children: [
              Positioned(
                right: -80,
                top: -60,
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    color: AppColors.brand.withValues(alpha: 0.35),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                left: 20,
                right: 32,
                top: 34,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      PersonAvatar(personId: 'me', size: 40, me: me),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'A neighbor asked you for a coffee',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Today 6:00 PM · Ground floor café',
                              style: TextStyle(
                                fontSize: 12,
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
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 56),
                  child: SizedBox(
                    width: 248,
                    child: GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 2.3,
                      physics: const NeverScrollableScrollPhysics(),
                      children: kMeetKinds.map((k) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: k.bg,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Icon(k.icon, size: 18, color: k.color),
                              const SizedBox(width: 8),
                              Text(
                                k.label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                  color: AppColors.ink,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      key: const ValueKey('ob2'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE2EBFB), Color(0xFFFCEBDC)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            left: 22,
            top: 34,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 230),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.esp.withValues(alpha: 0.14),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Text(
                'Hey! Ground floor café at 6 works?',
                style: TextStyle(fontSize: 13.5),
              ),
            ),
          ),
          Positioned(
            right: 22,
            top: 104,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: AppColors.esp,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Text(
                'Perfect, see you there',
                style: TextStyle(fontSize: 13.5, color: Colors.white),
              ),
            ),
          ),
          Positioned(
            right: 36,
            top: 168,
            child: PersonAvatar(
              personId: 'illustration',
              size: 64,
              border: Border.all(color: Colors.white, width: 4),
            ),
          ),
          Positioned(
            left: 22,
            right: 22,
            bottom: 32,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.brandTint,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFF0B98B)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.brand,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.coffee_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Coffee accepted',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          'Today 6:00 PM · Ground floor café',
                          style: TextStyle(
                            fontSize: 12.5,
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

  Widget _obPin(BoxConstraints c, double xf, double yf, double sz) {
    return Positioned(
      left: c.maxWidth * xf - 45,
      top: c.maxHeight * yf - 36,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: sz / 2,
            backgroundColor: AppColors.brand,
            child: const Icon(Icons.person_outline, color: Colors.white),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Text(
              'Nearby',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _ObRadarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final rMax = size.shortestSide * 0.46;
    canvas.drawCircle(
      center,
      rMax * 0.3,
      Paint()..color = AppColors.brand.withValues(alpha: 0.12),
    );
    canvas.drawCircle(
      center,
      rMax * 0.62,
      Paint()
        ..color = AppColors.brand.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke,
    );
    canvas.drawCircle(
      center,
      rMax,
      Paint()
        ..color = AppColors.brand.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke,
    );
    canvas.drawCircle(center, 9, Paint()..color = AppColors.brand);
    canvas.drawCircle(
      center,
      9,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
