import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import 'common_widgets.dart';

/// BrewNear logo mark (espresso cup + 3 signal arcs)
class BrewLogoMark extends StatelessWidget {
  final double size;
  final Color arcColor;
  final Color cupColor;

  const BrewLogoMark({
    super.key,
    this.size = 78,
    this.arcColor = AppColors.brand,
    this.cupColor = const Color(0xFF2B1D16),
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _BrewLogoPainter(arcColor: arcColor, cupColor: cupColor),
    );
  }
}

class _BrewLogoPainter extends CustomPainter {
  final Color arcColor;
  final Color cupColor;

  _BrewLogoPainter({required this.arcColor, required this.cupColor});

  @override
  void paint(Canvas canvas, Size size) {
    // viewBox="26 22 64 84"
    final sx = size.width / 64.0;
    final sy = size.height / 84.0;
    canvas.save();
    canvas.scale(sx, sy);
    canvas.translate(-26, -22);

    final arcPaint = Paint()
      ..color = arcColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    // 3 signal arcs centered around (57, 52)
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(57, 52), radius: 8),
      -math.pi * 0.75,
      math.pi * 0.5,
      false,
      arcPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(57, 52), radius: 18),
      -math.pi * 0.75,
      math.pi * 0.5,
      false,
      arcPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(57, 52), radius: 28),
      -math.pi * 0.75,
      math.pi * 0.5,
      false,
      arcPaint,
    );

    final cupFill = Paint()
      ..color = cupColor
      ..style = PaintingStyle.fill;
    final cupPath = Path()
      ..moveTo(34, 58)
      ..lineTo(80, 58)
      ..lineTo(80, 70)
      ..cubicTo(80, 84, 70, 92, 57, 92)
      ..cubicTo(44, 92, 34, 84, 34, 70)
      ..close();
    canvas.drawPath(cupPath, cupFill);

    final handlePaint = Paint()
      ..color = cupColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    final handlePath = Path()
      ..moveTo(80, 62)
      ..cubicTo(92, 62, 92, 80, 80, 80);
    canvas.drawPath(handlePath, handlePaint);

    canvas.drawLine(const Offset(28, 100), const Offset(86, 100), handlePaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BrewLogoPainter oldDelegate) =>
      oldDelegate.arcColor != arcColor || oldDelegate.cupColor != cupColor;
}

/// Verified starburst badge
class VerifiedBadge extends StatelessWidget {
  final double size;
  const VerifiedBadge({super.key, this.size = 17});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.square(size), painter: _VerifiedPainter());
  }
}

class _VerifiedPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s, s);
    final p = Path()
      ..moveTo(12, 2)
      ..lineTo(14.4, 4.1)
      ..lineTo(17.6, 3.8)
      ..lineTo(18.5, 6.9)
      ..lineTo(21.3, 8.5)
      ..lineTo(20.3, 11.5)
      ..lineTo(21.3, 14.5)
      ..lineTo(18.5, 16.1)
      ..lineTo(17.6, 19.2)
      ..lineTo(14.4, 18.9)
      ..lineTo(12, 21)
      ..lineTo(9.6, 18.9)
      ..lineTo(6.4, 19.2)
      ..lineTo(5.5, 16.1)
      ..lineTo(2.7, 14.5)
      ..lineTo(3.7, 11.5)
      ..lineTo(2.7, 8.5)
      ..lineTo(5.5, 6.9)
      ..lineTo(6.4, 3.8)
      ..lineTo(9.6, 4.1)
      ..close();
    canvas.drawPath(p, Paint()..color = AppColors.brand);
    final chk = Path()
      ..moveTo(8, 12)
      ..lineTo(11, 15)
      ..lineTo(16, 9);
    canvas.drawPath(
      chk,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Circular avatar for any person or 'me'
class PersonAvatar extends StatelessWidget {
  final String personId;
  final double size;
  final UserProfile? me;
  final BoxBorder? border;

  const PersonAvatar({
    super.key,
    required this.personId,
    required this.size,
    this.me,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (personId == 'me' || (me?.id.isNotEmpty == true && personId == me?.id)) {
      final photoPath = me?.photoPath ?? '';
      if (photoPath.startsWith('/uploads/') || photoPath.startsWith('http')) {
        child = Image.network(
          ApiClient.resolveMediaUrl(photoPath),
          width: size,
          height: size,
          fit: BoxFit.cover,
          loadingBuilder: (_, imgChild, progress) {
            if (progress == null) return imgChild;
            return ShimmerScope(
              child: ShimmerBox(
                width: size,
                height: size,
                borderRadius: size / 2,
              ),
            );
          },
        );
      } else if (photoPath.isNotEmpty && File(photoPath).existsSync()) {
        child = Image.file(
          File(photoPath),
          width: size,
          height: size,
          fit: BoxFit.cover,
        );
      } else {
        child = Container(
          width: size,
          height: size,
          color: AppColors.brand,
          alignment: Alignment.center,
          child: Text(
            me?.initials ?? 'KS',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: size * 0.36,
            ),
          ),
        );
      }
    } else {
      final p = personById(personId);
      if (p != null && p.photoUrl.isNotEmpty) {
        child = Image.network(
          ApiClient.resolveMediaUrl(p.photoUrl),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => CustomPaint(
            size: Size.square(size),
            painter: FaceAvatarPainter(person: p),
          ),
        );
      } else if (p != null && p.hasPhotoAsset) {
        child = Image.asset(
          'assets/photos/${p.id}.jpg',
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => CustomPaint(
            size: Size.square(size),
            painter: FaceAvatarPainter(person: p),
          ),
        );
      } else if (p != null) {
        child = CustomPaint(
          size: Size.square(size),
          painter: FaceAvatarPainter(person: p),
        );
      } else {
        child = Container(
          width: size,
          height: size,
          color: AppColors.brandSoft,
        );
      }
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: border,
        color: AppColors.brandSoft,
      ),
      child: ClipOval(child: child),
    );
  }
}

/// Drawn portrait for people without a photo.
class FaceAvatarPainter extends CustomPainter {
  final Person person;
  final bool drawBg;

  FaceAvatarPainter({required this.person, this.drawBg = true});

  static const _skins = [
    Color(0xFFF1C7A3),
    Color(0xFFD9A27A),
    Color(0xFFB87A52),
    Color(0xFF8D5A3B),
    Color(0xFFE8B48F),
  ];
  static const _hairs = [
    Color(0xFF1D1410),
    Color(0xFF3B2419),
    Color(0xFF5A3A24),
    Color(0xFF121212),
    Color(0xFF6B4A35),
  ];
  static const _shirts = [
    Color(0xFF2B4C7E),
    AppColors.brand,
    Color(0xFF2B1D16),
    Color(0xFF3F7D6B),
    Color(0xFF7A3E5D),
    Color(0xFF4B5563),
    Color(0xFFA0522D),
  ];
  static const _bgs = [
    [Color(0xFFFCEBDC), Color(0xFFF6C9A4)],
    [Color(0xFFE2EBFB), Color(0xFFB9CDF4)],
    [Color(0xFFEFE3F2), Color(0xFFD8BFE0)],
    [Color(0xFFDDF2E8), Color(0xFFAEDCC6)],
    [Color(0xFFF7E7D3), Color(0xFFEBC79C)],
    [Color(0xFFECE7E1), Color(0xFFD3C8BC)],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 64.0;
    canvas.save();
    canvas.scale(s, s);

    final sk = _skins[(person.look[0] as int) % _skins.length];
    final hs = person.look[1] as String;
    final hc = _hairs[(person.look[2] as int) % _hairs.length];
    final gl = (person.look[3] as int) == 1;
    final sh = _shirts[(person.look[4] as int) % _shirts.length];
    final idx = int.tryParse(person.id.substring(1)) ?? 0;
    final bg = _bgs[idx % _bgs.length];

    if (drawBg) {
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 64, 64),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: bg,
          ).createShader(const Rect.fromLTWH(0, 0, 64, 64)),
      );
    }

    // Back hair for long
    if (hs == 'long') {
      final back = Path()
        ..moveTo(18, 28)
        ..cubicTo(18, 16, 24, 10, 32, 10)
        ..cubicTo(40, 10, 46, 16, 46, 28)
        ..lineTo(46, 48)
        ..lineTo(39, 48)
        ..lineTo(39, 30)
        ..lineTo(25, 30)
        ..lineTo(25, 48)
        ..lineTo(18, 48)
        ..close();
      canvas.drawPath(back, Paint()..color = hc);
    }

    // Shirt
    final shirt = Path()
      ..moveTo(8, 64)
      ..cubicTo(10, 53, 19, 47, 32, 47)
      ..cubicTo(45, 47, 54, 53, 56, 64)
      ..close();
    canvas.drawPath(shirt, Paint()..color = sh);

    // Neck
    final neck = Path()
      ..moveTo(27, 40)
      ..lineTo(37, 40)
      ..lineTo(37, 48)
      ..quadraticBezierTo(32, 50, 27, 48)
      ..close();
    canvas.drawPath(neck, Paint()..color = sk);

    // Face & ears
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(32, 28), width: 24, height: 28),
      Paint()..color = sk,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(20.5, 29), width: 4, height: 6),
      Paint()..color = sk,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(43.5, 29), width: 4, height: 6),
      Paint()..color = sk,
    );

    // Hair
    final hairPaint = Paint()..color = hc;
    if (hs == 'bun') {
      canvas.drawCircle(const Offset(32, 11), 5.5, hairPaint);
      final p = Path()
        ..moveTo(20, 26)
        ..cubicTo(20, 17, 26, 12, 32, 12)
        ..cubicTo(38, 12, 44, 17, 44, 26)
        ..cubicTo(40, 20, 36, 19, 32, 19)
        ..cubicTo(28, 19, 24, 20, 20, 26)
        ..close();
      canvas.drawPath(p, hairPaint);
    } else if (hs == 'side') {
      final p = Path()
        ..moveTo(20, 27)
        ..cubicTo(19, 16, 26, 11, 33, 11)
        ..cubicTo(40, 11, 45, 16, 44, 24)
        ..cubicTo(39, 23, 34, 20, 31, 16)
        ..cubicTo(29, 21, 25, 25, 20, 27)
        ..close();
      canvas.drawPath(p, hairPaint);
    } else {
      final p = Path()
        ..moveTo(20, 26)
        ..cubicTo(20, 16, 26, 11, 32, 11)
        ..cubicTo(38, 11, 44, 16, 44, 26)
        ..cubicTo(41, 21, 37, 19, 32, 19)
        ..cubicTo(27, 19, 23, 21, 20, 26)
        ..close();
      canvas.drawPath(p, hairPaint);
    }

    // Eyes & cheeks & smile
    final eyePaint = Paint()..color = const Color(0xFF2B1D16);
    canvas.drawCircle(const Offset(27.5, 29), 1.3, eyePaint);
    canvas.drawCircle(const Offset(36.5, 29), 1.3, eyePaint);

    final cheekPaint = Paint()
      ..color = const Color(0xFFE8806A).withValues(alpha: 0.3);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(25, 33), width: 4.4, height: 2.6),
      cheekPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(39, 33), width: 4.4, height: 2.6),
      cheekPaint,
    );

    final smile = Path()
      ..moveTo(28.5, 35)
      ..quadraticBezierTo(32, 38, 35.5, 35);
    canvas.drawPath(
      smile,
      Paint()
        ..color = const Color(0xFF7A3B2B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );

    if (gl) {
      final gp = Paint()
        ..color = const Color(0xFF2B1D16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      canvas.drawCircle(const Offset(27.5, 29), 3.8, gp);
      canvas.drawCircle(const Offset(36.5, 29), 3.8, gp);
      canvas.drawLine(const Offset(31.3, 29), const Offset(32.7, 29), gp);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant FaceAvatarPainter oldDelegate) =>
      oldDelegate.person.id != person.id;
}

/// Custom scene illustrations ('sky', 'night', 'stage', 'desk', 'cafe', 'cake')
class SceneIllustration extends StatelessWidget {
  final String kind;
  final double? width;
  final double? height;

  const SceneIllustration({
    super.key,
    required this.kind,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(width ?? double.infinity, height ?? double.infinity),
      painter: _ScenePainter(kind: kind),
    );
  }
}

class _ScenePainter extends CustomPainter {
  final String kind;
  _ScenePainter({required this.kind});

  void _drawTower(
    Canvas canvas,
    double x,
    double y,
    double w,
    Color c,
    Color lit,
  ) {
    canvas.drawRect(Rect.fromLTWH(x, y, w, 300 - y), Paint()..color = c);
    final rows = ((300 - y) / 20).floor();
    final cols = (w / 16).floor();
    for (int r = 0; r < rows; r++) {
      for (int q = 0; q < cols; q++) {
        final op = ((r * 3 + q + x.toInt()) % 4 != 0) ? 0.25 : 0.85;
        canvas.drawRect(
          Rect.fromLTWH(x + 6 + q * 16, y + 10 + r * 20, 7, 10),
          Paint()..color = lit.withValues(alpha: op),
        );
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    // Cover fit like preserveAspectRatio="xMidYMid slice" on 400x300
    final scale = math.max(size.width / 400.0, size.height / 300.0);
    final dx = (size.width - 400.0 * scale) / 2.0;
    final dy = (size.height - 300.0 * scale) / 2.0;
    canvas.translate(dx, dy);
    canvas.scale(scale, scale);

    if (kind == 'sky') {
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 400, 300),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF08A3C), Color(0xFFFBD9B4)],
          ).createShader(const Rect.fromLTWH(0, 0, 400, 300)),
      );
      canvas.drawCircle(
        const Offset(300, 110),
        40,
        Paint()..color = const Color(0xFFFFF1DC),
      );
      _drawTower(
        canvas,
        10,
        120,
        80,
        const Color(0xFF7A4A33),
        const Color(0xFFFFD38A),
      );
      _drawTower(
        canvas,
        100,
        170,
        60,
        const Color(0xFF8F5A3E),
        const Color(0xFFFFD38A),
      );
      _drawTower(
        canvas,
        170,
        70,
        90,
        const Color(0xFF5A3526),
        const Color(0xFFFFD38A),
      );
      _drawTower(
        canvas,
        270,
        140,
        110,
        const Color(0xFF7A4A33),
        const Color(0xFFFFD38A),
      );
    } else if (kind == 'night') {
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 400, 300),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.55, 1.0],
            colors: [Color(0xFF1D1530), Color(0xFF7A3B4A), Color(0xFFE0864A)],
          ).createShader(const Rect.fromLTWH(0, 0, 400, 300)),
      );
      _drawTower(
        canvas,
        0,
        90,
        70,
        const Color(0xFF2A1A24),
        const Color(0xFFFFCC80),
      );
      _drawTower(
        canvas,
        80,
        50,
        60,
        const Color(0xFF2A1A24),
        const Color(0xFFFFCC80),
      );
      _drawTower(
        canvas,
        250,
        40,
        70,
        const Color(0xFF2A1A24),
        const Color(0xFFFFCC80),
      );
      _drawTower(
        canvas,
        330,
        100,
        70,
        const Color(0xFF2A1A24),
        const Color(0xFFFFCC80),
      );
      _drawTower(
        canvas,
        160,
        130,
        70,
        const Color(0xFF2A1A24),
        const Color(0xFFFFCC80),
      );
    } else if (kind == 'stage') {
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 400, 300),
        Paint()..color = const Color(0xFF2B1D16),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(60, 30, 280, 150),
          const Radius.circular(8),
        ),
        Paint()..color = const Color(0xFFFAF6F0),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(82, 52, 140, 16),
          const Radius.circular(5),
        ),
        Paint()..color = AppColors.brand,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(82, 80, 100, 9),
          const Radius.circular(4),
        ),
        Paint()..color = const Color(0xFFCBB9A8),
      );
      final bars = [40.0, 62.0, 54.0, 84.0, 104.0];
      for (int i = 0; i < bars.length; i++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(232 + i * 20, 166 - bars[i], 13, bars[i]),
            const Radius.circular(2),
          ),
          Paint()..color = i == 4 ? AppColors.brand : const Color(0xFF8A6450),
        );
      }
      canvas.drawRect(
        const Rect.fromLTWH(0, 200, 400, 100),
        Paint()..color = const Color(0xFF3B2A21),
      );
      for (int i = 0; i < 9; i++) {
        canvas.drawCircle(
          Offset(22.0 + i * 46, 250),
          18,
          Paint()..color = const Color(0xFF140C08),
        );
        final p = Path()
          ..moveTo(i * 46.0, 300)
          ..cubicTo(i * 46.0, 282, i * 46.0 + 10, 274, i * 46.0 + 22, 274)
          ..cubicTo(i * 46.0 + 34, 274, i * 46.0 + 44, 282, i * 46.0 + 44, 300)
          ..close();
        canvas.drawPath(p, Paint()..color = const Color(0xFF140C08));
      }
    } else if (kind == 'desk') {
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 400, 300),
        Paint()..color = const Color(0xFFF3E8DA),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(220, 20, 160, 150),
          const Radius.circular(8),
        ),
        Paint()..color = const Color(0xFFBCD6E6),
      );
      canvas.drawRect(
        const Rect.fromLTWH(232, 80, 34, 90),
        Paint()..color = const Color(0xFF8AA9BF),
      );
      canvas.drawRect(
        const Rect.fromLTWH(274, 44, 40, 126),
        Paint()..color = const Color(0xFF7895AA),
      );
      canvas.drawRect(
        const Rect.fromLTWH(322, 96, 44, 74),
        Paint()..color = const Color(0xFF8AA9BF),
      );
      final winP = Paint()
        ..color = const Color(0xFFF3E8DA)
        ..strokeWidth = 6;
      canvas.drawLine(const Offset(220, 95), const Offset(380, 95), winP);
      canvas.drawLine(const Offset(300, 20), const Offset(300, 170), winP);
      canvas.drawRect(
        const Rect.fromLTWH(0, 200, 400, 100),
        Paint()..color = const Color(0xFFC08A5B),
      );
      canvas.drawRect(
        const Rect.fromLTWH(0, 200, 400, 12),
        Paint()..color = const Color(0xFFD49B69),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(50, 100, 160, 104),
          const Radius.circular(10),
        ),
        Paint()..color = const Color(0xFF2B1D16),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(58, 108, 144, 86),
          const Radius.circular(5),
        ),
        Paint()..color = AppColors.brand,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(72, 122, 74, 10),
          const Radius.circular(5),
        ),
        Paint()..color = Colors.white,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(72, 142, 104, 7),
          const Radius.circular(3),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.6),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(72, 156, 88, 7),
          const Radius.circular(3),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.6),
      );
      final kb = Path()
        ..moveTo(38, 204)
        ..lineTo(234, 204)
        ..lineTo(220, 216)
        ..lineTo(52, 216)
        ..close();
      canvas.drawPath(kb, Paint()..color = const Color(0xFF3A2A22));
      final mug = Path()
        ..moveTo(262, 160)
        ..lineTo(318, 160)
        ..lineTo(318, 194)
        ..cubicTo(318, 206, 308, 212, 290, 212)
        ..cubicTo(272, 212, 262, 206, 262, 194)
        ..close();
      canvas.drawPath(mug, Paint()..color = const Color(0xFFFAF6F0));
    } else if (kind == 'cafe') {
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 400, 300),
        Paint()..color = const Color(0xFF3A2418),
      );
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 400, 150),
        Paint()..color = const Color(0xFF5A3A28),
      );
      for (int i = 0; i < 12; i++) {
        final cy = 40.0 + math.sin(i) * 8;
        final cx = i * 36.0 + 10;
        canvas.drawCircle(
          Offset(cx, cy),
          14,
          Paint()..color = const Color(0xFFFFD27A).withValues(alpha: 0.25),
        );
        canvas.drawCircle(
          Offset(cx, cy),
          3.5,
          Paint()..color = const Color(0xFFFFF1C4),
        );
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(40, 90, 120, 70),
          const Radius.circular(6),
        ),
        Paint()..color = const Color(0xFF2B1D16),
      );
      final tp = TextPainter(
        text: const TextSpan(
          text: 'BREW\n',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: AppColors.brand,
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout();
      tp.paint(canvas, Offset(100 - tp.width / 2, 110));
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(200, 250), width: 320, height: 60),
        Paint()..color = const Color(0xFFC08A5B),
      );
    } else {
      // cake (10,000 celebration)
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 400, 300),
        Paint()..color = const Color(0xFFFCEBDC),
      );
      final balloons = [
        [60.0, AppColors.brand],
        [110.0, const Color(0xFF3B6FD8)],
        [330.0, const Color(0xFF2F8F6B)],
        [290.0, AppColors.brand],
      ];
      for (int i = 0; i < balloons.length; i++) {
        final bx = balloons[i][0] as double;
        final bc = balloons[i][1] as Color;
        final by = 62.0 - i * 6;
        canvas.drawLine(
          Offset(bx, 130.0 - i * 6),
          Offset(bx, 80.0 - i * 6),
          Paint()
            ..color = const Color(0xFF958579)
            ..strokeWidth = 2,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(bx, by), width: 48, height: 60),
          Paint()..color = bc,
        );
      }
      canvas.drawRect(
        const Rect.fromLTWH(0, 220, 400, 80),
        Paint()..color = const Color(0xFFC08A5B),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(130, 146, 140, 78),
          const Radius.circular(8),
        ),
        Paint()..color = const Color(0xFFFAF6F0),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(130, 146, 140, 20),
          const Radius.circular(8),
        ),
        Paint()..color = AppColors.brand,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(150, 118, 100, 32),
          const Radius.circular(6),
        ),
        Paint()..color = const Color(0xFFFAF6F0),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(150, 118, 100, 10),
          const Radius.circular(5),
        ),
        Paint()..color = const Color(0xFFE9B57F),
      );
      for (final x in [170.0, 200.0, 230.0]) {
        canvas.drawRect(
          Rect.fromLTWH(x - 2, 98, 4, 20),
          Paint()..color = const Color(0xFF3B6FD8),
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, 94), width: 6, height: 10),
          Paint()..color = const Color(0xFFFFB02E),
        );
      }
      final tp = TextPainter(
        text: const TextSpan(
          text: '10,000',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: Color(0xFF2B1D16),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(200 - tp.width / 2, 180));
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ScenePainter oldDelegate) =>
      oldDelegate.kind != kind;
}

/// Radar background painter (roads, radial glow, concentric rings, center building)
class RadarBackgroundPainter extends CustomPainter {
  final double pulseProgress;
  final bool isScanning;

  const RadarBackgroundPainter({
    this.pulseProgress = 0.0,
    this.isScanning = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 390.0;
    final sy = size.height / 330.0;
    canvas.save();
    canvas.scale(sx, sy);

    // Roads
    final roadPaint = Paint()
      ..color = AppColors.line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(-10, 120)
        ..quadraticBezierTo(150, 100, 400, 160),
      roadPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(120, -10)
        ..quadraticBezierTo(140, 160, 110, 340),
      roadPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(260, -10)
        ..quadraticBezierTo(250, 180, 290, 340),
      roadPaint,
    );

    const center = Offset(195, 165);
    // Radial glow
    canvas.drawCircle(
      center,
      158,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.brand.withValues(alpha: 0.22),
            AppColors.brand.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: 158)),
    );

    // Dashed outer 1 km ring
    final dashPaint = Paint()
      ..color = AppColors.brand.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    const segments = 48;
    for (int i = 0; i < segments; i += 2) {
      final a1 = (i / segments) * 2 * math.pi;
      final a2 = ((i + 1) / segments) * 2 * math.pi;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: 150),
        a1,
        a2 - a1,
        false,
        dashPaint,
      );
    }

    // 500 m ring
    canvas.drawCircle(
      center,
      100,
      Paint()
        ..color = AppColors.brand.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Inner ring
    canvas.drawCircle(
      center,
      50,
      Paint()..color = AppColors.brand.withValues(alpha: 0.1),
    );
    canvas.drawCircle(
      center,
      50,
      Paint()
        ..color = AppColors.brand.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Labels
    final tp1 = TextPainter(
      text: const TextSpan(
        text: '1 km',
        style: TextStyle(fontSize: 10, color: AppColors.muted),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp1.paint(canvas, const Offset(300, 48));

    final tp2 = TextPainter(
      text: const TextSpan(
        text: '500 m',
        style: TextStyle(fontSize: 10, color: AppColors.muted),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp2.paint(canvas, const Offset(270, 90));

    // Center building
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(179, 128, 32, 38),
        const Radius.circular(4),
      ),
      Paint()..color = AppColors.esp,
    );
    for (int r = 0; r < 3; r++) {
      canvas.drawRect(
        Rect.fromLTWH(185, 134.0 + r * 9, 5, 5),
        Paint()..color = const Color(0xFFFAF6F0),
      );
      canvas.drawRect(
        Rect.fromLTWH(200, 134.0 + r * 9, 5, 5),
        Paint()..color = const Color(0xFFFAF6F0),
      );
    }

    // Center user dot + continuous expanding sonar pulse & rotating sweep
    const userDot = Offset(195, 172);
    for (int i = 0; i < 2; i++) {
      final t = (pulseProgress + i * 0.5) % 1.0;
      final radius = 10.0 + t * 145.0;
      final alpha = (1.0 - t) * (isScanning ? 0.48 : 0.28);
      canvas.drawCircle(
        userDot,
        radius,
        Paint()
          ..color = AppColors.brand.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isScanning ? 2.2 : 1.5,
      );
    }

    final sweepAngle = pulseProgress * 2 * math.pi;
    final sweepRect = Rect.fromCircle(center: userDot, radius: 150);
    canvas.drawArc(
      sweepRect,
      sweepAngle,
      0.95,
      true,
      Paint()
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: 0.95,
          colors: [
            AppColors.brand.withValues(alpha: 0.0),
            AppColors.brand.withValues(alpha: isScanning ? 0.28 : 0.16),
          ],
          transform: GradientRotation(sweepAngle),
        ).createShader(sweepRect),
    );

    canvas.drawCircle(userDot, 7, Paint()..color = AppColors.brand);
    canvas.drawCircle(
      userDot,
      7,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant RadarBackgroundPainter oldDelegate) =>
      oldDelegate.pulseProgress != pulseProgress ||
      oldDelegate.isScanning != isScanning;
}
