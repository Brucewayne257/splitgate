import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class TakeoffTransitionScreen extends StatefulWidget {
  final String passengerName;
  final VoidCallback onComplete;

  const TakeoffTransitionScreen({
    super.key,
    required this.passengerName,
    required this.onComplete,
  });

  @override
  State<TakeoffTransitionScreen> createState() =>
      _TakeoffTransitionScreenState();
}

class _TakeoffTransitionScreenState extends State<TakeoffTransitionScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          widget.onComplete();
        }
      });
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : const Color(0xFFFFF8DF),
      body: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final t = _ctrl.value;

          // Phase 1 (0.0 -> 0.42): Slow taxiing roll on the runway
          // Phase 2 (0.42 -> 0.88): Rapid acceleration & steep climb into clouds
          // Phase 3 (0.85 -> 1.0): Cloud cover dissolve into Terminal
          double planeX;
          double planeY;
          double pitchAngle;
          double planeScale;
          double planeOpacity;

          if (t < 0.42) {
            final p = Curves.easeIn.transform(t / 0.42);
            planeX = size.width * (0.08 + p * 0.24);
            planeY = size.height * 0.64;
            pitchAngle = 0.0;
            planeScale = 1.0;
            planeOpacity = 1.0;
          } else {
            final raw = ((t - 0.42) / 0.48).clamp(0.0, 1.0);
            final accel = Curves.easeInExpo.transform(raw);
            final lift = Curves.easeInCubic.transform(raw);
            planeX = size.width * (0.32 + accel * 0.88);
            planeY = size.height * (0.64 - lift * 0.62);
            pitchAngle = -0.45 * Curves.easeOut.transform(raw);
            planeScale = 1.0 - (raw * 0.28);
            planeOpacity = (1.0 - ((t - 0.78) / 0.16)).clamp(0.0, 1.0);
          }

          final cloudCover = ((t - 0.74) / 0.26).clamp(0.0, 1.0);
          final statusText = t < 0.35
              ? 'TAXIING TO RUNWAY 09R...'
              : t < 0.72
                  ? 'CLEARED FOR TAKEOFF • V1 ROTATE'
                  : 'ENTERING CRUISE ALTITUDE';

          return Stack(
            children: [
              // Sky Gradient
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: isDark
                          ? const [
                              Color(0xFF04070D),
                              Color(0xFF0C1524),
                              Color(0xFF000000),
                            ]
                          : const [
                              Color(0xFF87CEFA),
                              Color(0xFFFFF4CC),
                              Color(0xFFF8CB46),
                            ],
                    ),
                  ),
                ),
              ),

              // Upper Cloud Bank
              Positioned.fill(
                child: CustomPaint(
                  painter: _CloudAndRunwayPainter(
                    progress: t,
                    isDark: isDark,
                    planeX: planeX,
                    planeY: planeY,
                  ),
                ),
              ),

              // Boarding Header
              Positioned(
                top: size.height * 0.14,
                left: 24,
                right: 24,
                child: Opacity(
                  opacity: (1.0 - cloudCover).clamp(0.0, 1.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          statusText,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Welcome aboard,\n${widget.passengerName}',
                        style: TextStyle(
                          fontSize: 28,
                          height: 1.15,
                          fontWeight: FontWeight.w900,
                          color: isDark ? Colors.white : AppColors.lightText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Animated Aircraft
              Positioned(
                left: planeX - 28,
                top: planeY - 28,
                child: Opacity(
                  opacity: planeOpacity,
                  child: Transform.scale(
                    scale: planeScale,
                    child: Transform.rotate(
                      angle: (pi / 2) + pitchAngle,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.headerYellow
                              : AppColors.lightText,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.headerYellow.withAlpha(110),
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.flight_rounded,
                          size: 36,
                          color: isDark ? Colors.black : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Cloud Dissolve Curtain at Peak Climb
              if (cloudCover > 0)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      color: (isDark ? AppColors.darkBg : Colors.white)
                          .withAlpha((cloudCover * 245).toInt()),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _CloudAndRunwayPainter extends CustomPainter {
  final double progress;
  final bool isDark;
  final double planeX;
  final double planeY;

  _CloudAndRunwayPainter({
    required this.progress,
    required this.isDark,
    required this.planeX,
    required this.planeY,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final runwayY = size.height * 0.67;

    // Runway Asphalt
    final runwayPaint = Paint()
      ..color = isDark ? const Color(0xFF1A1E26) : const Color(0xFF2B3038);
    canvas.drawRect(
      Rect.fromLTWH(0, runwayY, size.width, 46),
      runwayPaint,
    );

    // Animated Runway Center Dashes (scroll faster as plane accelerates)
    final dashSpeed = progress < 0.42
        ? progress * 180
        : (0.42 * 180) + pow((progress - 0.42) * 14, 2) * 28;
    final dashPaint = Paint()
      ..color = AppColors.headerYellow
      ..strokeWidth = 3;
    for (double x = -80; x < size.width + 80; x += 48) {
      final shifted = ((x - dashSpeed) % (size.width + 120)) - 60;
      canvas.drawLine(
        Offset(shifted, runwayY + 23),
        Offset(shifted + 22, runwayY + 23),
        dashPaint,
      );
    }

    // Contrail behind plane once airborne
    if (progress > 0.40) {
      final trailPaint = Paint()
        ..color = (isDark ? AppColors.headerYellow : Colors.white).withAlpha(150)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(max(0, planeX - 90), min(runwayY - 6, planeY + 42)),
        Offset(planeX - 18, planeY + 6),
        trailPaint,
      );
    }

    // Soft Drifting Cloud Bank at Top Right where Plane Disappears
    final cloudColor = isDark
        ? const Color(0xFF1E2636).withAlpha(220)
        : Colors.white.withAlpha(235);
    final cloudPaint = Paint()..color = cloudColor;
    final drift = progress * 55;

    _drawCloud(canvas, Offset(size.width * 0.78 - drift * 0.4, size.height * 0.16), 54, cloudPaint);
    _drawCloud(canvas, Offset(size.width * 0.92 - drift * 0.7, size.height * 0.24), 66, cloudPaint);
    _drawCloud(canvas, Offset(size.width * 0.62 - drift * 0.3, size.height * 0.28), 44, cloudPaint);
    _drawCloud(canvas, Offset(size.width * 0.24 - drift * 0.2, size.height * 0.36), 36, cloudPaint);
  }

  void _drawCloud(Canvas canvas, Offset c, double r, Paint p) {
    canvas.drawCircle(c, r, p);
    canvas.drawCircle(Offset(c.dx - r * 0.75, c.dy + r * 0.15), r * 0.72, p);
    canvas.drawCircle(Offset(c.dx + r * 0.78, c.dy + r * 0.18), r * 0.68, p);
  }

  @override
  bool shouldRepaint(covariant _CloudAndRunwayPainter old) =>
      old.progress != progress || old.isDark != isDark;
}