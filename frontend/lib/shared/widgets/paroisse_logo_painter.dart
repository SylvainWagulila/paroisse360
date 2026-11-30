import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Dessine le logo Paroisse360 sur une grille de 512 x 512.
///
/// Chaque progression va de `0.0` (invisible) à `1.0` (complet), ce qui permet
/// au splash animé de composer le logo étape par étape.
class ParoisseLogoPainter extends CustomPainter {
  const ParoisseLogoPainter({
    this.tile = 1,
    this.ring = 1,
    this.church = 1,
    this.dot = 1,
  });

  final double tile;
  final double ring;
  final double church;
  final double dot;

  static const double _cx = 256;
  static const double _cy = 256;
  static const double _ringRadius = 178;

  static double _rad(double deg) => deg * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 512);

    _paintTile(canvas);
    _paintRing(canvas);
    _paintDot(canvas);
    _paintChurch(canvas);

    canvas.restore();
  }

  void _paintTile(Canvas canvas) {
    if (tile <= 0) return;
    const bounds = Rect.fromLTWH(0, 0, 512, 512);
    final rrect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(2, 2, 508, 508),
      const Radius.circular(118),
    );

    canvas.saveLayer(
      bounds,
      Paint()..color = Colors.white.withValues(alpha: tile),
    );

    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 0),
          const Offset(512, 512),
          [AppColors.primaryLight, AppColors.primary, AppColors.primaryDark],
          [0.0, 0.55, 1.0],
        ),
    );

    // Halo de lumière centre-haut.
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(256, 195),
          310,
          [
            const Color(0xFF23506E).withValues(alpha: 0.75),
            const Color(0xFF23506E).withValues(alpha: 0.0),
          ],
        ),
    );

    // Contour verre.
    canvas.drawRRect(
      rrect.deflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.borderGlass,
    );

    canvas.restore();
  }

  void _paintRing(Canvas canvas) {
    if (ring <= 0) return;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 20
      ..strokeCap = StrokeCap.round
      ..shader = ui.Gradient.linear(
        const Offset(60, 90),
        const Offset(450, 430),
        [AppColors.ctaIridescentStart, AppColors.ctaIridescentEnd],
      );

    canvas.drawArc(
      Rect.fromCircle(center: const Offset(_cx, _cy), radius: _ringRadius),
      _rad(-40),
      _rad(300) * ring,
      false,
      paint,
    );
  }

  void _paintDot(Canvas canvas) {
    if (dot <= 0) return;
    // Le point arrive d'un tour complet d'orbite et ralentit jusqu'à -70°.
    final angle = _rad(-70 + 360 * (1 - dot));
    final pos = Offset(
      _cx + _ringRadius * math.cos(angle),
      _cy + _ringRadius * math.sin(angle),
    );
    final appear = (dot * 4).clamp(0.0, 1.0);

    canvas.drawCircle(
      pos,
      27 * appear,
      Paint()..color = AppColors.primary,
    );
    canvas.drawCircle(
      pos,
      17 * appear,
      Paint()
        ..shader = ui.Gradient.linear(
          pos - const Offset(17, 17),
          pos + const Offset(17, 17),
          [
            Color.lerp(AppColors.accent, Colors.white, 0.25)!,
            AppColors.accent,
          ],
        ),
    );
  }

  void _paintChurch(Canvas canvas) {
    if (church <= 0) return;

    canvas.save();
    canvas.saveLayer(
      const Rect.fromLTWH(0, 0, 512, 512),
      Paint()..color = Colors.white.withValues(alpha: church),
    );

    // Montée douce de l'église, puis mise à l'échelle du logo final.
    canvas.translate(256, 262 + 18 * (1 - church));
    canvas.scale(1.28);
    canvas.translate(-256, -257);

    final body = Path()
      ..moveTo(190, 356)
      ..lineTo(190, 282)
      ..lineTo(256, 232)
      ..lineTo(322, 282)
      ..lineTo(322, 356)
      ..close();

    canvas.drawPath(
      body,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 232),
          const Offset(0, 356),
          [Colors.white, AppColors.ctaIridescentStart],
        ),
    );

    // Croix.
    final white = Paint()..color = Colors.white;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(248.5, 158, 15, 84),
        const Radius.circular(7.5),
      ),
      white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(228, 180, 56, 15),
        const Radius.circular(7.5),
      ),
      white,
    );

    // Porte en arche.
    final door = Path()
      ..moveTo(236, 356)
      ..lineTo(236, 318)
      ..arcToPoint(
        const Offset(276, 318),
        radius: const Radius.circular(20),
        clockwise: true,
      )
      ..lineTo(276, 356)
      ..close();
    canvas.drawPath(door, Paint()..color = AppColors.primary);

    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(ParoisseLogoPainter old) =>
      old.tile != tile ||
      old.ring != ring ||
      old.church != church ||
      old.dot != dot;
}
