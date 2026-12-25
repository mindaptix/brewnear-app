import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/illustrations.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _popCtrl;
  late final AnimationController _dotsCtrl;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _popCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();

    _dotsCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();

    final delay = ref.read(appProvider).onboarded ? 1100 : 1800;
    _timer = Timer(Duration(milliseconds: delay), () {
      if (mounted) ref.read(appProvider.notifier).finishSplash();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _popCtrl.dispose();
    _dotsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        _timer?.cancel();
        ref.read(appProvider.notifier).finishSplash();
      },
      child: Scaffold(
        backgroundColor: AppColors.esp,
        body: SafeArea(
          child: SizedBox.expand(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ScaleTransition(
                      scale: CurvedAnimation(
                        parent: _popCtrl,
                        curve: Curves.easeOutBack,
                      ),
                      child: FadeTransition(
                        opacity: _popCtrl,
                        child: Container(
                          width: 112,
                          height: 112,
                          decoration: BoxDecoration(
                            color: AppColors.canvas,
                            borderRadius: BorderRadius.circular(32),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black54,
                                blurRadius: 40,
                                offset: Offset(0, 16),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: const BrewLogoMark(size: 78),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    RichText(
                      text: const TextSpan(
                        style: TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.2,
                          color: AppColors.canvas,
                        ),
                        children: [
                          TextSpan(text: 'Brew'),
                          TextSpan(
                            text: 'Near',
                            style: TextStyle(color: AppColors.brand),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Coffee with the people next door',
                      style: TextStyle(
                        fontSize: 15,
                        color: AppColors.canvas.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 40),
                    AnimatedBuilder(
                      animation: _dotsCtrl,
                      builder: (_, _) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(3, (i) {
                            final phase = ((_dotsCtrl.value + i * 0.25) % 1.0);
                            final op = phase < 0.5
                                ? 1.0 - phase * 1.5
                                : 0.25 + (phase - 0.5) * 1.5;
                            return Container(
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: AppColors.brand.withValues(
                                  alpha: op.clamp(0.25, 1.0),
                                ),
                                shape: BoxShape.circle,
                              ),
                            );
                          }),
                        );
                      },
                    ),
                  ],
                ),
                Positioned(
                  bottom: 32,
                  child: Text(
                    'Made for the towers around you',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.canvas.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
