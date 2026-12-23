import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

import '../app_config.dart';

/// Prototipteki kalkan/kilit açılış animasyonu (60fps `AnimationController` + `CustomPainter`).
/// Koyu Arduvaz `#070A12` zeminde ~0.95 sn akıcı çizim yapar.
class BetaSplashScreen extends StatefulWidget {
  const BetaSplashScreen({
    super.key,
    this.subtitle = 'Uygulama Test & Kapalı Beta Topluluğu',
    this.onFinished,
  });

  final String subtitle;
  final VoidCallback? onFinished;

  @override
  State<BetaSplashScreen> createState() => _BetaSplashScreenState();
}

class _BetaSplashScreenState extends State<BetaSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.onFinished?.call();
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070A12),
      body: Stack(
        alignment: Alignment.center,
        children: [
          // Aurora arka parıltı (`.splash-aurora`)
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final scale = 0.90 + 0.16 * Curves.easeOut.transform(_controller.value);
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 280,
                  height: 280,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Color(0x576366F1),
                        Color(0x3810B981),
                        Color(0x00070A12),
                      ],
                      stops: [0.0, 0.45, 0.72],
                    ),
                  ),
                ),
              );
            },
          ),
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              final shieldT =
                  Curves.easeOutCubic.transform((t / 0.65).clamp(0.0, 1.0));
              final shackleT = Curves.easeOutBack
                  .transform(((t - 0.40) / 0.38).clamp(0.0, 1.0));
              final checkT = Curves.easeOut
                  .transform(((t - 0.55) / 0.35).clamp(0.0, 1.0));
              final textT = Curves.easeOutCubic
                  .transform(((t - 0.38) / 0.42).clamp(0.0, 1.0));

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 84,
                    height: 84,
                    child: CustomPaint(
                      painter: _ShieldLockPainter(
                        shieldProgress: shieldT,
                        shackleProgress: shackleT,
                        checkProgress: checkT,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Opacity(
                    opacity: textT,
                    child: Transform.translate(
                      offset: Offset(0, 12 * (1 - textT)),
                      child: Column(
                        children: [
                          const Text(
                            AppConfig.appName,
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                              color: Color(0xFFF8FAFC),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            widget.subtitle,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ShieldLockPainter extends CustomPainter {
  const _ShieldLockPainter({
    required this.shieldProgress,
    required this.shackleProgress,
    required this.checkProgress,
  });

  final double shieldProgress;
  final double shackleProgress;
  final double checkProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 84.0;
    final sy = size.height / 84.0;
    canvas.save();
    canvas.scale(sx, sy);

    // 1) Kalkan konturu (prototipteki M42 8 L14 19.5 V39.5 ... Z)
    final shield = Path()
      ..moveTo(42, 8)
      ..lineTo(14, 19.5)
      ..lineTo(14, 39.5)
      ..cubicTo(14, 56.8, 25.9, 71.9, 42, 76.5)
      ..cubicTo(58.1, 71.9, 70, 56.8, 70, 39.5)
      ..lineTo(70, 19.5)
      ..close();

    final fillPaint = Paint()
      ..color = Color.fromRGBO(99, 102, 241, 0.09 * shieldProgress)
      ..style = PaintingStyle.fill;
    canvas.drawPath(shield, fillPaint);

    final shieldStroke = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF818CF8), Color(0xFF10B981)],
      ).createShader(const Rect.fromLTWH(12, 8, 60, 68))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    _drawTrimmedPath(canvas, shield, shieldProgress, shieldStroke);

    // 2) Yukarı hafifçe açılan kilit halkası (`.shackle`)
    if (shackleProgress > 0) {
      final opacity = shackleProgress.clamp(0.0, 1.0);
      final lift = 4.0 - 6.0 * shackleProgress;
      canvas.save();
      canvas.translate(0, lift);
      final shackle = Path()
        ..moveTo(33, 39)
        ..lineTo(33, 32.5)
        ..cubicTo(33, 27.5, 37, 23.5, 42, 23.5)
        ..cubicTo(47, 23.5, 51, 27.5, 51, 32.5)
        ..lineTo(51, 36);
      final shacklePaint = Paint()
        ..color = Color.fromRGBO(226, 232, 240, opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(shackle, shacklePaint);
      canvas.restore();
    }

    // 3) Kilit gövdesi (`rect 29, 39, 26x20, rx=6`)
    if (shieldProgress > 0.25) {
      final bodyOpacity = ((shieldProgress - 0.25) / 0.5).clamp(0.0, 1.0);
      final bodyRect = RRect.fromRectAndRadius(
        const Rect.fromLTWH(29, 39, 26, 20),
        const Radius.circular(6),
      );
      canvas.drawRRect(
        bodyRect,
        Paint()
          ..color = Color.fromRGBO(16, 185, 129, 0.16 * bodyOpacity)
          ..style = PaintingStyle.fill,
      );
      canvas.drawRRect(
        bodyRect,
        Paint()
          ..color = Color.fromRGBO(52, 211, 153, bodyOpacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }

    // 4) Onay tiki (`.check-mark`)
    if (checkProgress > 0) {
      final check = Path()
        ..moveTo(37, 49.5)
        ..lineTo(40.5, 53)
        ..lineTo(47.5, 45.5);
      final checkPaint = Paint()
        ..color = const Color(0xFFA7F3D0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      _drawTrimmedPath(canvas, check, checkProgress, checkPaint);
    }

    canvas.restore();
  }

  void _drawTrimmedPath(
    Canvas canvas,
    Path path,
    double progress,
    Paint paint,
  ) {
    if (progress <= 0) return;
    if (progress >= 1) {
      canvas.drawPath(path, paint);
      return;
    }
    for (final PathMetric metric in path.computeMetrics()) {
      final extract = metric.extractPath(0, metric.length * progress);
      canvas.drawPath(extract, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ShieldLockPainter oldDelegate) =>
      oldDelegate.shieldProgress != shieldProgress ||
      oldDelegate.shackleProgress != shackleProgress ||
      oldDelegate.checkProgress != checkProgress;
}
