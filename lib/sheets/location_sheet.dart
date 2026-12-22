import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class LocationSheet extends ConsumerStatefulWidget {
  const LocationSheet({super.key});

  @override
  ConsumerState<LocationSheet> createState() => _LocationSheetState();
}

class _LocationSheetState extends ConsumerState<LocationSheet> with SingleTickerProviderStateMixin {
  final TextEditingController _searchCtrl = TextEditingController();
  late final AnimationController _sandCtrl;
  Timer? _debounce;
  bool _loading = false;
  bool _loadingPlaces = false;
  String? _error;
  List<Map<String, dynamic>> _places = const [];

  @override
  void initState() {
    super.initState();
    _sandCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadNearbyPlaces());
  }

  @override
  void dispose() {
    _sandCtrl.dispose();
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadNearbyPlaces() async {
    setState(() => _loadingPlaces = true);
    final places = await ref.read(appProvider.notifier).fetchNearbyPlaces();
    if (!mounted) return;
    setState(() {
      _loadingPlaces = false;
      _places = places;
    });
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      if (!mounted) return;
      if (query.trim().length < 2) {
        _loadNearbyPlaces();
        return;
      }
      setState(() => _loadingPlaces = true);
      final results = await ref.read(appProvider.notifier).searchRealPlaces(query);
      if (!mounted) return;
      setState(() {
        _loadingPlaces = false;
        _places = results;
      });
    });
  }

  Future<void> _useCurrentLocation() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final notifier = ref.read(appProvider.notifier);
    final err = await notifier.fetchAndUseCurrentLocation();
    if (!mounted) return;
    if (err == null) {
      unawaited(notifier.scanNearby());
      Navigator.of(context).pop();
    } else {
      setState(() {
        _loading = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifier = ref.read(appProvider.notifier);
    final state = ref.watch(appProvider);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      padding: EdgeInsets.fromLTRB(20, 10, 20, 24 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFDDD0C3),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.brandSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.location_on_rounded, color: AppColors.brandDeep, size: 24),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Where are you right now?',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        'Use GPS or search a real place nearby.',
                        style: TextStyle(fontSize: 13, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    notifier.markLocationPrompted();
                    Navigator.of(context).pop();
                  },
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.line),
                    ),
                    child: const Icon(Icons.close_rounded, size: 18),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: _loading ? null : _useCurrentLocation,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 150),
                opacity: _loading ? 0.92 : 1.0,
                child: Container(
                  height: 54,
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  decoration: BoxDecoration(
                    color: AppColors.brand,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.brand.withValues(alpha: 0.35),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_loading)
                        AnimatedBuilder(
                          animation: _sandCtrl,
                          builder: (_, _) => CustomPaint(
                            size: const Size(20, 24),
                            painter: _SandHourglassPainter(
                              progress: _sandCtrl.value,
                              frameColor: Colors.white,
                              sandColor: const Color(0xFFFFE0C2),
                            ),
                          ),
                        )
                      else
                        const Icon(Icons.my_location_rounded, size: 20, color: Colors.white),
                      const SizedBox(width: 10),
                      Text(
                        _loading ? 'Getting current location…' : 'Use current location',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDE5E5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _error!,
                      style: const TextStyle(fontSize: 12.5, color: Color(0xFFB3261E), fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: () => Geolocator.openAppSettings(),
                      child: const Text(
                        'Open app settings',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.brandDeep,
                          fontWeight: FontWeight.w800,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search real area, café, or building…',
                prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.muted),
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.line, width: 1.5),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.brand, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _searchCtrl.text.trim().length >= 2 ? 'Search results' : 'Real places near you',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink2),
                ),
                if (_loadingPlaces)
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.brand),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (_loading || _loadingPlaces) ...[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.brandTint,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFF0B98B)),
                ),
                child: Row(
                  children: [
                    AnimatedBuilder(
                      animation: _sandCtrl,
                      builder: (_, _) => CustomPaint(
                        size: const Size(26, 32),
                        painter: _SandHourglassPainter(
                          progress: _sandCtrl.value,
                          frameColor: AppColors.esp,
                          sandColor: AppColors.brand,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _loading ? 'Pinpointing your location…' : 'Finding real places near you…',
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Hang tight, reading GPS & nearby spots',
                            style: TextStyle(fontSize: 12, color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              ShimmerScope(
                child: Column(
                  children: List.generate(
                    2,
                    (_) => const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: ShimmerBox(width: double.infinity, height: 54, borderRadius: 16),
                    ),
                  ),
                ),
              ),
            ] else if (_places.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.line),
                ),
                child: Text(
                  state.currentLocationName != null
                      ? 'Current location: ${state.currentLocationName}'
                      : 'Tap "Use current location" or type above to search real places near you.',
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ),
            ..._places.map((pl) {
              final name = pl['name'] as String? ?? '';
              final sub = pl['subtitle'] as String? ?? '';
              final lat = (pl['latitude'] as num?)?.toDouble();
              final lng = (pl['longitude'] as num?)?.toDouble();
              final dist = pl['dist'] as int?;
              final isSelected = state.currentLocationName == name;

              return GestureDetector(
                onTap: () {
                  notifier.setCurrentLocation(name: name, lat: lat, lng: lng);
                  unawaited(notifier.scanNearby());
                  Navigator.of(context).pop();
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.brandTint : AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected ? AppColors.brand : AppColors.line,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.place_rounded,
                        size: 20,
                        color: isSelected ? AppColors.brandDeep : AppColors.muted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                            ),
                            if (sub.isNotEmpty)
                              Text(
                                sub,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: AppColors.muted),
                              ),
                          ],
                        ),
                      ),
                      if (dist != null)
                        Text(
                          formatDist(dist),
                          style: const TextStyle(
                            fontSize: 12,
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
    );
  }
}

class _SandHourglassPainter extends CustomPainter {
  final double progress;
  final Color frameColor;
  final Color sandColor;

  _SandHourglassPainter({
    required this.progress,
    required this.frameColor,
    required this.sandColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    // Top & bottom caps
    final capPaint = Paint()
      ..color = frameColor
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.16, 2), Offset(w * 0.84, 2), capPaint);
    canvas.drawLine(Offset(w * 0.16, h - 2), Offset(w * 0.84, h - 2), capPaint);

    // Top bulb outline
    final topBulb = Path()
      ..moveTo(w * 0.22, 3)
      ..lineTo(w * 0.78, 3)
      ..quadraticBezierTo(w * 0.78, cy * 0.72, cx + 1.5, cy)
      ..lineTo(cx - 1.5, cy)
      ..quadraticBezierTo(w * 0.22, cy * 0.72, w * 0.22, 3)
      ..close();

    // Bottom bulb outline
    final bottomBulb = Path()
      ..moveTo(cx - 1.5, cy)
      ..lineTo(cx + 1.5, cy)
      ..quadraticBezierTo(w * 0.78, cy + (h - cy) * 0.28, w * 0.78, h - 3)
      ..lineTo(w * 0.22, h - 3)
      ..quadraticBezierTo(w * 0.22, cy + (h - cy) * 0.28, cx - 1.5, cy)
      ..close();

    final sandPaint = Paint()..color = sandColor;

    // Draining sand in top bulb
    canvas.save();
    canvas.clipPath(topBulb);
    final topLevel = 3 + (cy - 3) * progress;
    canvas.drawRect(Rect.fromLTRB(0, topLevel, w, cy), sandPaint);
    canvas.restore();

    // Filling sand mound in bottom bulb
    canvas.save();
    canvas.clipPath(bottomBulb);
    final bottomTop = (h - 3) - (h - 3 - cy) * (0.15 + 0.85 * progress);
    final mound = Path()
      ..moveTo(0, h)
      ..lineTo(0, bottomTop + 3)
      ..quadraticBezierTo(cx, bottomTop - 3, w, bottomTop + 3)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(mound, sandPaint);
    canvas.restore();

    // Falling sand grains in the middle stream
    final streamPaint = Paint()
      ..color = sandColor
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 3; i++) {
      final gt = (progress * 3 + i * 0.33) % 1.0;
      final gy = cy + gt * (h - 5 - cy);
      canvas.drawCircle(Offset(cx, gy), 1.1, streamPaint);
    }

    // Glass frame stroke
    final framePaint = Paint()
      ..color = frameColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(topBulb, framePaint);
    canvas.drawPath(bottomBulb, framePaint);
  }

  @override
  bool shouldRepaint(covariant _SandHourglassPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.frameColor != frameColor ||
      oldDelegate.sandColor != sandColor;
}
