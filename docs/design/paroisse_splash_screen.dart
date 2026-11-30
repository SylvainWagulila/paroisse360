// lib/features/splash/paroisse_splash_screen.dart
//
// Splash animé Paroisse360 : le logo se dessine en vectoriel (CustomPainter),
// ce qui garde une netteté parfaite à toutes les densités d'écran.
//
// Séquence (~2,6 s) :
//   1. La tuile du logo apparaît (fondu + léger zoom)
//   2. L'anneau 360° se dessine
//   3. L'église se lève, croix incluse
//   4. Le point ambre fait un tour d'orbite puis se pose
//   5. Le nom « Paroisse360 » puis la ligne « GESTION DE PAROISSE » apparaissent
//
// Utilisation :
//   ParoisseSplashScreen(onFinished: () => context.go('/login'))
//
// Pour éviter un flash blanc avant le premier frame Flutter, ajouter aussi
// flutter_native_splash avec logo_icon.png :
//   flutter_native_splash:
//     color: "#122D40"
//     image: assets/branding/logo_icon.png

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';

class ParoisseSplashScreen extends StatefulWidget {
  const ParoisseSplashScreen({
    super.key,
    required this.onFinished,
    this.duration = const Duration(milliseconds: 2600),
    this.holdAfter = const Duration(milliseconds: 450),
  });

  /// Appelé une fois l'animation terminée (et la pause finale écoulée).
  final VoidCallback onFinished;
  final Duration duration;
  final Duration holdAfter;

  @override
  State<ParoisseSplashScreen> createState() => _ParoisseSplashScreenState();
}

class _ParoisseSplashScreenState extends State<ParoisseSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    // Accessibilité : si les animations sont désactivées, on affiche
    // directement l'état final.
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1.0;
      _finishAfterHold();
    } else {
      _controller.forward().whenComplete(_finishAfterHold);
    }
  }

  Future<void> _finishAfterHold() async {
    await Future<void>.delayed(widget.holdAfter);
    if (mounted) widget.onFinished();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _seg(double begin, double end, [Curve curve = Curves.easeOutCubic]) {
    return Interval(begin, end, curve: curve).transform(_controller.value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final tile = _seg(0.00, 0.25);
              final ring = _seg(0.15, 0.60, Curves.easeInOutCubic);
              final church = _seg(0.35, 0.65);
              final dot = _seg(0.50, 0.85);
              final word = _seg(0.65, 0.90);
              final tagline = _seg(0.78, 1.00);

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Transform.scale(
                    scale: 0.92 + 0.08 * tile,
                    child: SizedBox(
                      width: 132,
                      height: 132,
                      child: CustomPaint(
                        painter: ParoisseLogoPainter(
                          tile: tile,
                          ring: ring,
                          church: church,
                          dot: dot,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Opacity(
                    opacity: word,
                    child: Transform.translate(
                      offset: Offset(0, 12 * (1 - word)),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'Paroisse',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 34,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -1.0,
                                color: AppColors.textOnDarkPrimary,
                              ),
                            ),
                            TextSpan(
                              text: '360',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 34,
                                fontWeight: FontWeight.w500,
                                letterSpacing: -0.6,
                                color: AppColors.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Opacity(
                    opacity: tagline,
                    child: Text(
                      'GESTION DE PAROISSE',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 3.6,
                        color: AppColors.textOnDarkSecondary,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Dessine le logo Paroisse360 sur une grille de 512 x 512.
/// Chaque paramètre va de 0.0 (invisible) à 1.0 (complet).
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

    // Halo de lumière centre-haut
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

    // Contour verre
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

    // Croix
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

    // Porte en arche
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
