import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Procedurally animated UKKMate mascot (**Miko** — a cheerful arctic fox cub)
/// rendered with [CustomPainter] so it moves smoothly with a transparent
/// background (no bubble/box needed): waving paw, blinking eyes, wagging tail,
/// ear twitch, and gentle breathing/bobbing.
class MikoMascotWidget extends StatefulWidget {
  final double size;
  final bool showShadow;

  const MikoMascotWidget({
    super.key,
    this.size = 76,
    this.showShadow = true,
  });

  @override
  State<MikoMascotWidget> createState() => _MikoMascotWidgetState();
}

class _MikoMascotWidgetState extends State<MikoMascotWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _MikoPainter(
              t: _controller.value,
              showShadow: widget.showShadow,
            ),
          );
        },
      ),
    );
  }
}

class _MikoPainter extends CustomPainter {
  final double t;
  final bool showShadow;

  _MikoPainter({required this.t, required this.showShadow});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final phase = t * 2 * math.pi;

    // Continuous smooth motion curves
    final bob = math.sin(phase) * s * 0.025;
    final tailWag = math.sin(phase * 2) * 0.24;
    final waveAngle = -0.35 + math.sin(phase * 3) * 0.34;
    final earTwitch = math.sin(phase * 2 + 0.8) * 0.05;

    // Blink briefly around t = 0.82..0.90
    double blinkOpen = 1.0;
    if (t > 0.80 && t < 0.90) {
      final local = (t - 0.80) / 0.10;
      blinkOpen = (1.0 - math.sin(local * math.pi)).clamp(0.08, 1.0);
    }

    final whiteFur = Paint()..color = const Color(0xFFF8FAFF);
    final softShade = Paint()..color = const Color(0xFFDCE7FA);
    final royalBlue = Paint()..color = const Color(0xFF135CE2);
    final skyBlue = Paint()..color = const Color(0xFF5CA2FF);
    final darkInk = Paint()..color = const Color(0xFF1A2238);
    final cheekPink = Paint()..color = const Color(0x66FF8FA3);
    final goldStar = Paint()..color = const Color(0xFFF5A623);
    final outline = Paint()
      ..color = const Color(0xFF28417A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (s * 0.022).clamp(1.0, 2.6)
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    // Soft floating shadow underneath
    if (showShadow) {
      final shadowScale = 1.0 - (bob / (s * 0.12));
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(s * 0.5, s * 0.93),
          width: s * 0.44 * shadowScale,
          height: s * 0.07 * shadowScale,
        ),
        Paint()..color = const Color(0x330B1426),
      );
    }

    canvas.save();
    canvas.translate(0, bob);

    // --- Wagging Fluffy Tail (behind body) ---
    canvas.save();
    canvas.translate(s * 0.64, s * 0.72);
    canvas.rotate(tailWag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(s * 0.24, -s * 0.06, s * 0.22, -s * 0.28)
      ..quadraticBezierTo(s * 0.10, -s * 0.18, s * 0.06, s * 0.05)
      ..close();
    canvas.drawPath(tailPath, whiteFur);
    // Blue tail tip
    final tailTip = Path()
      ..moveTo(s * 0.14, -s * 0.17)
      ..quadraticBezierTo(s * 0.23, -s * 0.21, s * 0.22, -s * 0.28)
      ..quadraticBezierTo(s * 0.15, -s * 0.23, s * 0.12, -s * 0.13)
      ..close();
    canvas.drawPath(tailTip, royalBlue);
    canvas.drawPath(tailPath, outline);
    canvas.restore();

    // --- Body ---
    final bodyRect = Rect.fromCenter(
      center: Offset(s * 0.5, s * 0.73),
      width: s * 0.36,
      height: s * 0.29,
    );
    canvas.drawOval(bodyRect, whiteFur);
    canvas.drawOval(bodyRect, outline);

    // Soft belly patch
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.5, s * 0.76),
        width: s * 0.22,
        height: s * 0.18,
      ),
      softShade,
    );

    // Feet
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.41, s * 0.87),
        width: s * 0.13,
        height: s * 0.08,
      ),
      whiteFur,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.41, s * 0.87),
        width: s * 0.13,
        height: s * 0.08,
      ),
      outline,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.59, s * 0.87),
        width: s * 0.13,
        height: s * 0.08,
      ),
      whiteFur,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.59, s * 0.87),
        width: s * 0.13,
        height: s * 0.08,
      ),
      outline,
    );

    // --- Waving Left Paw (user's left) ---
    canvas.save();
    canvas.translate(s * 0.34, s * 0.69);
    canvas.rotate(waveAngle);
    final armRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(-s * 0.055, -s * 0.22, s * 0.11, s * 0.24),
      Radius.circular(s * 0.06),
    );
    canvas.drawRRect(armRect, whiteFur);
    canvas.drawRRect(armRect, outline);
    // Cute blue paw pad
    canvas.drawCircle(Offset(0, -s * 0.16), s * 0.025, skyBlue);
    canvas.drawCircle(Offset(-s * 0.022, -s * 0.195), s * 0.011, skyBlue);
    canvas.drawCircle(Offset(0, -s * 0.203), s * 0.011, skyBlue);
    canvas.drawCircle(Offset(s * 0.022, -s * 0.195), s * 0.011, skyBlue);
    canvas.restore();

    // Resting Right Arm
    canvas.save();
    canvas.translate(s * 0.64, s * 0.70);
    canvas.rotate(-0.25);
    final rArm = RRect.fromRectAndRadius(
      Rect.fromLTWH(-s * 0.045, 0, s * 0.09, s * 0.15),
      Radius.circular(s * 0.05),
    );
    canvas.drawRRect(rArm, whiteFur);
    canvas.drawRRect(rArm, outline);
    canvas.restore();

    // --- Scarf & Gold Star Pin ---
    final scarfRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(s * 0.5, s * 0.62),
        width: s * 0.34,
        height: s * 0.095,
      ),
      Radius.circular(s * 0.05),
    );
    canvas.drawRRect(scarfRect, royalBlue);
    canvas.drawRRect(scarfRect, outline);
    // Scarf tails
    final scarfTail = Path()
      ..moveTo(s * 0.45, s * 0.65)
      ..lineTo(s * 0.41, s * 0.73)
      ..lineTo(s * 0.50, s * 0.68)
      ..lineTo(s * 0.58, s * 0.73)
      ..lineTo(s * 0.55, s * 0.65)
      ..close();
    canvas.drawPath(scarfTail, royalBlue);
    canvas.drawPath(scarfTail, outline);
    // Gold star pin
    _drawStar(canvas, Offset(s * 0.5, s * 0.64), s * 0.048, goldStar);

    // --- Ears (twitch gently) ---
    _drawEar(canvas, s, isLeft: true, twitch: earTwitch, whiteFur: whiteFur, skyBlue: skyBlue, royalBlue: royalBlue, outline: outline);
    _drawEar(canvas, s, isLeft: false, twitch: -earTwitch, whiteFur: whiteFur, skyBlue: skyBlue, royalBlue: royalBlue, outline: outline);

    // --- Head ---
    final headRect = Rect.fromCenter(
      center: Offset(s * 0.5, s * 0.42),
      width: s * 0.56,
      height: s * 0.43,
    );
    canvas.drawOval(headRect, whiteFur);
    canvas.drawOval(headRect, outline);

    // Forehead tuft
    final tuft = Path()
      ..moveTo(s * 0.44, s * 0.22)
      ..lineTo(s * 0.48, s * 0.16)
      ..lineTo(s * 0.51, s * 0.21)
      ..lineTo(s * 0.55, s * 0.17)
      ..lineTo(s * 0.56, s * 0.23)
      ..close();
    canvas.drawPath(tuft, whiteFur);

    // Rosy cheeks
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.31, s * 0.48),
        width: s * 0.10,
        height: s * 0.055,
      ),
      cheekPink,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.69, s * 0.48),
        width: s * 0.10,
        height: s * 0.055,
      ),
      cheekPink,
    );

    // Sparkling Blinking Eyes
    for (final cx in [s * 0.39, s * 0.61]) {
      final eyeH = s * 0.095 * blinkOpen;
      final eyeRect = Rect.fromCenter(
        center: Offset(cx, s * 0.42),
        width: s * 0.085,
        height: eyeH,
      );
      canvas.drawOval(eyeRect, darkInk);
      if (blinkOpen > 0.45) {
        canvas.drawCircle(
          Offset(cx - s * 0.016, s * 0.398),
          s * 0.018,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(
          Offset(cx + s * 0.014, s * 0.435),
          s * 0.008,
          Paint()..color = Colors.white,
        );
      }
    }

    // Nose
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.5, s * 0.485),
        width: s * 0.055,
        height: s * 0.036,
      ),
      darkInk,
    );

    // Happy smile
    final smile = Path()
      ..moveTo(s * 0.44, s * 0.52)
      ..quadraticBezierTo(s * 0.47, s * 0.56, s * 0.50, s * 0.515)
      ..quadraticBezierTo(s * 0.53, s * 0.56, s * 0.56, s * 0.52);
    canvas.drawPath(
      smile,
      Paint()
        ..color = const Color(0xFF1A2238)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.018).clamp(1.0, 2.2)
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();
  }

  void _drawEar(
    Canvas canvas,
    double s, {
    required bool isLeft,
    required double twitch,
    required Paint whiteFur,
    required Paint skyBlue,
    required Paint royalBlue,
    required Paint outline,
  }) {
    final sign = isLeft ? -1.0 : 1.0;
    canvas.save();
    canvas.translate(s * (0.5 + sign * 0.16), s * 0.28);
    canvas.rotate(twitch + sign * 0.18);

    final outer = Path()
      ..moveTo(-s * 0.09, s * 0.04)
      ..quadraticBezierTo(sign * s * 0.02, -s * 0.24, s * 0.08, s * 0.03)
      ..close();
    canvas.drawPath(outer, whiteFur);

    final inner = Path()
      ..moveTo(-s * 0.045, s * 0.02)
      ..quadraticBezierTo(sign * s * 0.01, -s * 0.15, s * 0.045, s * 0.015)
      ..close();
    canvas.drawPath(inner, skyBlue);

    // Blue ear tip
    final tip = Path()
      ..moveTo(-s * 0.025, -s * 0.095)
      ..quadraticBezierTo(sign * s * 0.01, -s * 0.175, s * 0.03, -s * 0.09)
      ..close();
    canvas.drawPath(tip, royalBlue);

    canvas.drawPath(outer, outline);
    canvas.restore();
  }

  void _drawStar(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    for (int i = 0; i < 10; i++) {
      final r = i.isEven ? radius : radius * 0.45;
      final angle = (i * math.pi / 5) - (math.pi / 2);
      final pt = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _MikoPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.showShadow != showShadow;
}
