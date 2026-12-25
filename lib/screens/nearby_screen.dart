import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/illustrations.dart';

class NearbyScreen extends ConsumerStatefulWidget {
  final ValueChanged<Person> onOpenPerson;
  final ValueChanged<Person> onAskPerson;
  final VoidCallback onOpenLocation;

  const NearbyScreen({
    super.key,
    required this.onOpenPerson,
    required this.onAskPerson,
    required this.onOpenLocation,
  });

  @override
  ConsumerState<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends ConsumerState<NearbyScreen>
    with SingleTickerProviderStateMixin {
  static const List<String> _roles = [
    'All',
    'Open now',
    'Founders',
    'Engineering',
    'Design',
    'Sales',
  ];
  late final AnimationController _radarCtrl;

  @override
  void initState() {
    super.initState();
    _radarCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _radarCtrl.dispose();
    super.dispose();
  }

  List<Person> _filteredPeople(List<Person> source, String roleFilter) {
    var list = [...source]..sort((a, b) => a.dist.compareTo(b.dist));
    switch (roleFilter) {
      case 'Open now':
        list = list.where((p) => p.open).toList();
      case 'Founders':
        list = list
            .where(
              (p) =>
                  RegExp(r'Founder|CEO', caseSensitive: false).hasMatch(p.role),
            )
            .toList();
      case 'Engineering':
        list = list
            .where(
              (p) => RegExp(
                r'Engineer|Data',
                caseSensitive: false,
              ).hasMatch(p.role),
            )
            .toList();
      case 'Design':
        list = list
            .where(
              (p) => RegExp(r'Design', caseSensitive: false).hasMatch(p.role),
            )
            .toList();
      case 'Sales':
        list = list
            .where(
              (p) => RegExp(r'Sales', caseSensitive: false).hasMatch(p.role),
            )
            .toList();
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appProvider);
    final notifier = ref.read(appProvider.notifier);
    final list = _filteredPeople(state.nearbyPeople, state.roleFilter);

    return Column(
      children: [
        // Top header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Around you',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                    Text(
                      state.hasLocation
                          ? 'Within ${state.nearbyRadiusMeters} m of ${state.activeLocationName}'
                          : 'Location not set',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              AppIconButton(
                icon: Icons.radar_rounded,
                onTap: notifier.increaseNearbyRadius,
              ),
              if (state.roleFilter != 'All') ...[
                const SizedBox(width: 8),
                AppIconButton(
                  icon: Icons.tune_rounded,
                  onTap: () {
                    notifier.setRoleFilter('All');
                    notifier.showToast('Filter reset');
                  },
                ),
              ],
            ],
          ),
        ),

        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 20),
            children: [
              if (!state.visibleOnRadar)
                Container(
                  margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.brandTint,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFF0B98B)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.visibility_off_outlined,
                        size: 18,
                        color: AppColors.brandDeep,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'You are hidden from the radar',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: notifier.toggleVisibleOnRadar,
                        child: const Text(
                          'Go visible',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.brandDeep,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              // Filter chips
              SizedBox(
                height: 38,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: _roles.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final r = _roles[i];
                    final on = state.roleFilter == r;
                    return GestureDetector(
                      onTap: () {
                        notifier.setRoleFilter(r);
                        notifier.scanNearby(role: r);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: on ? AppColors.esp : AppColors.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: on ? AppColors.esp : AppColors.line,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (r == 'Open now') ...[
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: AppColors.ok,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                            Text(
                              r,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: on ? Colors.white : AppColors.ink2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Radar
              const SizedBox(height: 8),
              SizedBox(
                height: 330,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Stack(
                      children: [
                        Positioned.fill(
                          child: AnimatedBuilder(
                            animation: _radarCtrl,
                            builder: (_, _) => CustomPaint(
                              painter: RadarBackgroundPainter(
                                pulseProgress: _radarCtrl.value,
                                isScanning: state.isScanningNearby,
                              ),
                            ),
                          ),
                        ),
                        if (state.isScanningNearby)
                          Positioned(
                            top: 12,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.esp,
                                  borderRadius: BorderRadius.circular(999),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.16,
                                      ),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 13,
                                      height: 13,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.brand,
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Finding people near you…',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ...List.generate(list.length, (i) {
                          final p = list[i];
                          final r =
                              math.min(44.0, 18.0 + p.dist / 22.0) / 100.0;
                          final rad = p.ang * math.pi / 180.0;
                          final xFrac = 0.5 + math.cos(rad) * r;
                          final yFrac = 0.5 + math.sin(rad) * r * 0.86;
                          final avatarSize = i < 3 ? 52.0 : 44.0;
                          final labelText = i < 3
                              ? '${p.firstName} · ${formatDist(p.dist)}'
                              : p.firstName;
                          final visible = !state.isScanningNearby;

                          return Positioned(
                            left: constraints.maxWidth * xFrac - 42,
                            top: 330 * yFrac - (avatarSize / 2 + 10),
                            width: 84,
                            child: AnimatedBuilder(
                              animation: _radarCtrl,
                              builder: (_, child) {
                                final bob =
                                    math.sin(
                                      _radarCtrl.value * 2 * math.pi + i * 0.9,
                                    ) *
                                    2.5;
                                return Transform.translate(
                                  offset: Offset(0, bob),
                                  child: child,
                                );
                              },
                              child: AnimatedScale(
                                scale: visible ? 1.0 : 0.25,
                                duration: Duration(milliseconds: 280 + i * 70),
                                curve: Curves.easeOutBack,
                                child: AnimatedOpacity(
                                  opacity: visible ? 1.0 : 0.0,
                                  duration: Duration(
                                    milliseconds: 220 + i * 60,
                                  ),
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => widget.onOpenPerson(p),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Stack(
                                          clipBehavior: Clip.none,
                                          children: [
                                            Container(
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: const Color(
                                                      0xFF2B1D16,
                                                    ).withValues(alpha: 0.35),
                                                    blurRadius: 12,
                                                    offset: const Offset(0, 5),
                                                  ),
                                                ],
                                              ),
                                              child: PersonAvatar(
                                                personId: p.id,
                                                size: avatarSize,
                                                me: state.me,
                                                border: Border.all(
                                                  color: Colors.white,
                                                  width: 3,
                                                ),
                                              ),
                                            ),
                                            if (p.open)
                                              Positioned(
                                                top: 0,
                                                right: 2,
                                                child: Container(
                                                  width: 13,
                                                  height: 13,
                                                  decoration: BoxDecoration(
                                                    color: AppColors.ok,
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                      color: Colors.white,
                                                      width: 2.5,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: i == 0
                                                ? AppColors.brand
                                                : AppColors.surface,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withValues(
                                                  alpha: 0.12,
                                                ),
                                                blurRadius: 6,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: Text(
                                            labelText,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: i == 0
                                                  ? Colors.white
                                                  : AppColors.ink,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    );
                  },
                ),
              ),

              if (!state.isScanningNearby && list.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 18),
                  child: Column(
                    children: [
                      Text(
                        state.nearbyError ??
                            (state.hasLocation
                                ? 'No one is here within ${state.nearbyRadiusMeters} m yet.'
                                : 'Set your location to see people around you.'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (state.nearbyError != null)
                        BrewButton(
                          label: 'Try again',
                          small: true,
                          onTap: notifier.scanNearby,
                        )
                      else if (!state.hasLocation)
                        BrewButton(
                          label: 'Set location',
                          small: true,
                          onTap: widget.onOpenLocation,
                        )
                      else if (state.nearbyRadiusMeters < 1000)
                        BrewButton(
                          label: 'Search wider',
                          small: true,
                          onTap: notifier.increaseNearbyRadius,
                        ),
                    ],
                  ),
                ),

              // People list
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: list.map((p) {
                    return AppCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => widget.onOpenPerson(p),
                              child: Row(
                                children: [
                                  PersonAvatar(
                                    personId: p.id,
                                    size: 50,
                                    me: state.me,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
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
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 15.5,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            if (p.verified)
                                              const VerifiedBadge(size: 15),
                                          ],
                                        ),
                                        Text(
                                          '${p.role}, ${p.co}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                        RichText(
                                          text: TextSpan(
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              color: AppColors.muted,
                                            ),
                                            children: [
                                              TextSpan(
                                                text: formatDist(p.dist),
                                                style: const TextStyle(
                                                  color: AppColors.brandDeep,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              if (p.open)
                                                const TextSpan(
                                                  text: ' · Open now',
                                                  style: TextStyle(
                                                    color: AppColors.ok,
                                                    fontWeight: FontWeight.w700,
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
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => widget.onAskPerson(p),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.brandSoft,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.coffee_rounded,
                                color: AppColors.brandDeep,
                                size: 20,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
