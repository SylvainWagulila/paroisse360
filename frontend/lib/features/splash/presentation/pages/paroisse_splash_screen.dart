import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/paroisse_logo_painter.dart';

/// Splash animé Paroisse360 : le logo se dessine en vectoriel (CustomPainter),
/// ce qui garde une netteté parfaite à toutes les densités d'écran.
///
/// Séquence (~2,6 s) :
///   1. La tuile du logo apparaît (fondu + léger zoom)
///   2. L'anneau 360° se dessine
///   3. L'église se lève, croix incluse
///   4. Le point ambre fait un tour d'orbite puis se pose
///   5. Le nom « Paroisse360 » puis la ligne « GESTION DE PAROISSE » apparaissent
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
