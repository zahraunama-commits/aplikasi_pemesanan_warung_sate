import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/widgets/custom_animation.dart';

/// Maskot **SateKu** orisinal bergaya 3D menggemaskan dengan 6 animasi
/// terkoordinasi penuh (tanpa emoji, murni native Flutter `CustomPainter`):
///
/// - **Bounce**: melompat elastis naik-turun + efek squash & stretch.
/// - **Wobble**: bergoyang lembut kiri-kanan.
/// - **Blink**: mata besar berkedip secara natural.
/// - **Wave**: tangan kecil melambai menyapa pengguna.
/// - **Steam**: partikel asap sate naik, melebar, lalu menghilang perlahan.
/// - **Glow**: cahaya hangat di belakang maskot berdenyut pelan.
class SatayMascot extends StatefulWidget {
  const SatayMascot({
    super.key,
    this.size = 200,
    this.showSteam = true,
    this.showGlow = true,
    this.excitedMode = false,
    this.holdFoodBag = false,
    this.glowColor = SateKuColors.goldenYellow,
  });

  final double size;
  final bool showSteam;
  final bool showGlow;

  /// Jika `true`, maskot melompat lebih ceria, kedua tangan terangkat,
  /// dan senyum lebih lebar (dipakai di Onboarding halaman 3).
  final bool excitedMode;

  /// Menampilkan kotak makanan kecil hangat di tangan kiri maskot.
  final bool holdFoodBag;

  final Color glowColor;

  @override
  State<SatayMascot> createState() => _SatayMascotState();
}

class _SatayMascotState extends State<SatayMascot>
    with TickerProviderStateMixin {
  late final AnimationController _motionController;
  late final AnimationController _blinkController;
  late final AnimationController _steamController;

  @override
  void initState() {
    super.initState();

    // Siklus utama 2.4 detik untuk bounce, wobble, wave, dan glow.
    _motionController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.excitedMode ? 1700 : 2400),
    )..repeat();

    // Siklus kedipan natural ~3.4 detik (terbuka lama, kedip cepat).
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..repeat();

    // Siklus asap sate mengalir pelan dan berkesinambungan.
    _steamController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant SatayMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.excitedMode != widget.excitedMode) {
      _motionController.duration =
          Duration(milliseconds: widget.excitedMode ? 1700 : 2400);
      if (_motionController.isAnimating) {
        _motionController.repeat();
      }
    }
  }

  @override
  void dispose() {
    _motionController.dispose();
    _blinkController.dispose();
    _steamController.dispose();
    super.dispose();
  }

  double _computeBlinkAmount(double t) {
    // 0.0 = mata terbuka penuh, 1.0 = mata tertutup penuh.
    if (t >= 0.72 && t <= 0.76) {
      return (t - 0.72) / 0.04;
    }
    if (t > 0.76 && t <= 0.80) {
      return 1.0 - ((t - 0.76) / 0.04);
    }
    // Kedipan ganda tipis sesekali untuk kesan hidup.
    if (t >= 0.83 && t <= 0.86) {
      return ((t - 0.83) / 0.03) * 0.9;
    }
    if (t > 0.86 && t <= 0.89) {
      return (1.0 - ((t - 0.86) / 0.03)) * 0.9;
    }
    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    final merged = Listenable.merge([
      _motionController,
      _blinkController,
      _steamController,
    ]);

    return RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size * 1.18,
        child: AnimatedBuilder(
          animation: merged,
          builder: (context, _) {
            final mt = _motionController.value;
            final angle = mt * 2 * math.pi;

            // A. Bounce + squash & stretch.
            final rawJump = (math.sin(angle * 2) + 1) / 2;
            final jumpCurve = Curves.easeOutCubic.transform(rawJump);
            final jumpHeight =
                (widget.excitedMode ? widget.size * 0.09 : widget.size * 0.055);
            final bounceY = -jumpCurve * jumpHeight;

            final impact = (1.0 - rawJump).clamp(0.0, 1.0);
            final scaleX = 1.0 + (impact * 0.045) - (rawJump * 0.02);
            final scaleY = 1.0 - (impact * 0.045) + (rawJump * 0.025);

            // B. Wobble rotation.
            final wobble = math.sin(angle) *
                (widget.excitedMode ? 0.085 : 0.055);

            // C. Blink amount.
            final blink = _computeBlinkAmount(_blinkController.value);

            // D. Wave hand angle.
            final waveAngle = math.sin(angle * 3) *
                (widget.excitedMode ? 0.55 : 0.42);

            // F. Pulsing glow.
            final glowPulse = 0.72 + 0.28 * ((math.sin(angle) + 1) / 2);

            // Ground shadow reacts inversely to jump height.
            final shadowScale = 1.0 - (jumpCurve * 0.26);
            final shadowOpacity = 0.28 - (jumpCurve * 0.11);

            return Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                if (widget.showGlow)
                  Positioned(
                    top: widget.size * 0.12,
                    child: Transform.scale(
                      scale: 0.92 + (glowPulse * 0.16),
                      child: Container(
                        width: widget.size * 0.92,
                        height: widget.size * 0.92,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              widget.glowColor
                                  .withValues(alpha: 0.46 * glowPulse),
                              SateKuColors.satayOrange
                                  .withValues(alpha: 0.22 * glowPulse),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.55, 1.0],
                          ),
                        ),
                      ),
                    ),
                  ),

                // Bayangan lembut di tanah.
                Positioned(
                  bottom: widget.size * 0.03,
                  child: Transform.scale(
                    scaleX: shadowScale,
                    scaleY: 1.0,
                    child: Container(
                      width: widget.size * 0.54,
                      height: widget.size * 0.10,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: SateKuColors.darkBrown
                            .withValues(alpha: shadowOpacity),
                      ),
                    ),
                  ),
                ),

                // E. Asap sate mengalir ke atas.
                if (widget.showSteam)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _SteamPainter(
                          progress: _steamController.value,
                        ),
                      ),
                    ),
                  ),

                // Maskot sate 3D utama.
                Transform.translate(
                  offset: Offset(0, bounceY + widget.size * 0.05),
                  child: Transform.rotate(
                    angle: wobble,
                    child: Transform.scale(
                      scaleX: scaleX,
                      scaleY: scaleY,
                      child: CustomPaint(
                        size: Size(widget.size, widget.size),
                        painter: _SatayMascotPainter(
                          blink: blink,
                          waveAngle: waveAngle,
                          excitedMode: widget.excitedMode,
                          holdFoodBag: widget.holdFoodBag,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SteamPainter extends CustomPainter {
  const _SteamPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final puffs = <({double xFactor, double phase, double radius, double drift})>[
      (xFactor: 0.34, phase: 0.00, radius: 13, drift: 10),
      (xFactor: 0.50, phase: 0.28, radius: 16, drift: -8),
      (xFactor: 0.66, phase: 0.54, radius: 12, drift: 9),
      (xFactor: 0.42, phase: 0.72, radius: 10, drift: -11),
      (xFactor: 0.58, phase: 0.14, radius: 11, drift: 7),
    ];

    for (final puff in puffs) {
      final t = (progress + puff.phase) % 1.0;
      final startY = size.height * 0.36;
      final endY = size.height * 0.02;
      final y = startY + (endY - startY) * t;
      final x = (size.width * puff.xFactor) +
          math.sin(t * math.pi * 2.2) * puff.drift;

      // Fade in di awal, fade out lembut saat naik tinggi.
      final fadeIn = (t / 0.22).clamp(0.0, 1.0);
      final fadeOut = ((1.0 - t) / 0.45).clamp(0.0, 1.0);
      final opacity = fadeIn * fadeOut * 0.52;

      final radius = (puff.radius * (size.width / 200)) * (0.65 + t * 0.85);
      final paint = Paint()
        ..color = SateKuColors.cream.withValues(alpha: opacity)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.55);

      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SteamPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _SatayMascotPainter extends CustomPainter {
  const _SatayMascotPainter({
    required this.blink,
    required this.waveAngle,
    required this.excitedMode,
    required this.holdFoodBag,
  });

  final double blink;
  final double waveAngle;
  final bool excitedMode;
  final bool holdFoodBag;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;

    _drawSkewer(canvas, cx, w, h);
    _drawLegs(canvas, cx, w, h);
    _drawLeftArm(canvas, cx, w, h);
    _drawRightWavingArm(canvas, cx, w, h);

    // 3 potong sate 3D (bawah → tengah → atas).
    _drawMeatPiece(
      canvas,
      center: Offset(cx, h * 0.675),
      rx: w * 0.245,
      ry: h * 0.115,
      baseColors: const [
        Color(0xFFF6A548),
        Color(0xFFC96B1E),
        Color(0xFF7B3914),
      ],
      hasCharSpots: true,
    );

    _drawMeatPiece(
      canvas,
      center: Offset(cx, h * 0.465),
      rx: w * 0.285,
      ry: h * 0.132,
      baseColors: const [
        Color(0xFFFFB75E),
        Color(0xFFE07B20),
        Color(0xFF8C4118),
      ],
      hasCharSpots: false,
    );

    _drawMeatPiece(
      canvas,
      center: Offset(cx, h * 0.255),
      rx: w * 0.245,
      ry: h * 0.115,
      baseColors: const [
        Color(0xFFF6A548),
        Color(0xFFC96B1E),
        Color(0xFF7B3914),
      ],
      hasCharSpots: true,
    );

    // Efek saus kacang mengkilap di potongan atas & sedikit di tengah.
    _drawPeanutSauceGlaze(canvas, cx, w, h);

    // Wajah lucu di potongan tengah.
    _drawCuteFace(canvas, Offset(cx, h * 0.468), w);

    // Jika mode membawa makanan (Onboarding halaman 3).
    if (holdFoodBag) {
      _drawFoodBox(canvas, Offset(cx - w * 0.30, h * 0.56), w);
    }
  }

  void _drawSkewer(Canvas canvas, double cx, double w, double h) {
    final stickW = w * 0.044;
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, h * 0.54),
        width: stickW,
        height: h * 0.80,
      ),
      Radius.circular(stickW * 0.5),
    );

    // Ujung tusuk runcing di atas.
    final tipPath = Path()
      ..moveTo(cx, h * 0.045)
      ..lineTo(cx - stickW * 0.52, h * 0.17)
      ..lineTo(cx + stickW * 0.52, h * 0.17)
      ..close();

    final stickPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFF4D5A3),
          SateKuColors.skewerWood,
          SateKuColors.skewerShadow,
        ],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ).createShader(rect.outerRect);

    final outlinePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.011
      ..color = SateKuColors.darkBrown.withValues(alpha: 0.72);

    canvas.drawPath(tipPath, stickPaint);
    canvas.drawPath(tipPath, outlinePaint);
    canvas.drawRRect(rect, stickPaint);
    canvas.drawRRect(rect, outlinePaint);
  }

  void _drawMeatPiece(
    Canvas canvas, {
    required Offset center,
    required double rx,
    required double ry,
    required List<Color> baseColors,
    required bool hasCharSpots,
  }) {
    final rect = Rect.fromCenter(center: center, width: rx * 2, height: ry * 2);
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(ry * 0.86));

    // Soft ambient shadow under piece.
    canvas.drawRRect(
      shape.shift(Offset(0, ry * 0.16)),
      Paint()
        ..color = SateKuColors.darkBrown.withValues(alpha: 0.24)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, rx * 0.10),
    );

    // 3D radial shading.
    final fillPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.34, -0.45),
        radius: 1.15,
        colors: baseColors,
        stops: const [0.0, 0.56, 1.0],
      ).createShader(rect);

    canvas.drawRRect(shape, fillPaint);

    // Char spots (bekas bakaran arang yang menggugah selera).
    if (hasCharSpots) {
      final charPaint = Paint()
        ..color = SateKuColors.darkBrown.withValues(alpha: 0.30);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx - rx * 0.48, center.dy + ry * 0.28),
          width: rx * 0.34,
          height: ry * 0.22,
        ),
        charPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx + rx * 0.50, center.dy - ry * 0.16),
          width: rx * 0.26,
          height: ry * 0.18,
        ),
        charPaint,
      );
    }

    // Top-left 3D specular highlight.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx - rx * 0.34, center.dy - ry * 0.46),
        width: rx * 0.58,
        height: ry * 0.26,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );

    // Dark brown cartoon outline.
    canvas.drawRRect(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = rx * 0.055
        ..color = SateKuColors.darkBrown,
    );
  }

  void _drawPeanutSauceGlaze(Canvas canvas, double cx, double w, double h) {
    final topY = h * 0.145;
    final saucePath = Path()
      ..moveTo(cx - w * 0.225, topY + h * 0.068)
      ..quadraticBezierTo(cx - w * 0.20, topY - h * 0.015, cx, topY - h * 0.012)
      ..quadraticBezierTo(
        cx + w * 0.20,
        topY - h * 0.015,
        cx + w * 0.225,
        topY + h * 0.068,
      )
      // Tetesan saus kacang mengkilap.
      ..quadraticBezierTo(
        cx + w * 0.20,
        topY + h * 0.145,
        cx + w * 0.14,
        topY + h * 0.115,
      )
      ..quadraticBezierTo(
        cx + w * 0.10,
        topY + h * 0.10,
        cx + w * 0.065,
        topY + h * 0.155,
      )
      ..quadraticBezierTo(
        cx + w * 0.03,
        topY + h * 0.185,
        cx - w * 0.005,
        topY + h * 0.135,
      )
      ..quadraticBezierTo(
        cx - w * 0.05,
        topY + h * 0.095,
        cx - w * 0.105,
        topY + h * 0.142,
      )
      ..quadraticBezierTo(
        cx - w * 0.15,
        topY + h * 0.17,
        cx - w * 0.18,
        topY + h * 0.105,
      )
      ..quadraticBezierTo(
        cx - w * 0.21,
        topY + h * 0.09,
        cx - w * 0.225,
        topY + h * 0.068,
      )
      ..close();

    final bounds = saucePath.getBounds();
    canvas.drawPath(
      saucePath,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFFC0743A),
            SateKuColors.peanutBrown,
            Color(0xFF6B3414),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(bounds),
    );

    // Kilau saus kacang glossy.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - w * 0.09, topY + h * 0.032),
        width: w * 0.11,
        height: h * 0.025,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.45),
    );
    canvas.drawCircle(
      Offset(cx - w * 0.015, topY + h * 0.025),
      w * 0.012,
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );

    // Taburan kacang / wijen kecil di atas saus.
    final speckPaint = Paint()..color = SateKuColors.goldenYellow;
    canvas.drawCircle(Offset(cx + w * 0.08, topY + h * 0.035), w * 0.010, speckPaint);
    canvas.drawCircle(Offset(cx + w * 0.03, topY + h * 0.072), w * 0.009, speckPaint);
    canvas.drawCircle(Offset(cx - w * 0.06, topY + h * 0.082), w * 0.009, speckPaint);

    canvas.drawPath(
      saucePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.010
        ..color = SateKuColors.darkBrown,
    );
  }

  void _drawCuteFace(Canvas canvas, Offset center, double w) {
    final eyeOffsetX = w * 0.105;
    final eyeY = center.dy - w * 0.018;
    final eyeR = w * 0.048;

    // Pipi merah muda lucu.
    final cheekPaint = Paint()
      ..color = SateKuColors.cheekPink.withValues(alpha: 0.72)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.010);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx - w * 0.175, center.dy + w * 0.032),
        width: w * 0.072,
        height: w * 0.042,
      ),
      cheekPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx + w * 0.175, center.dy + w * 0.032),
        width: w * 0.072,
        height: w * 0.042,
      ),
      cheekPaint,
    );

    // Mata kiri & kanan (berkedip smooth).
    for (final side in [-1.0, 1.0]) {
      final ex = center.dx + side * eyeOffsetX;
      if (blink > 0.65) {
        // Mata tertutup membentuk garis lengkung bahagia.
        final closedEye = Path()
          ..moveTo(ex - eyeR * 0.9, eyeY)
          ..quadraticBezierTo(ex, eyeY + eyeR * 0.65, ex + eyeR * 0.9, eyeY);
        canvas.drawPath(
          closedEye,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = w * 0.019
            ..color = SateKuColors.darkBrown,
        );
      } else {
        final openFactor = (1.0 - blink).clamp(0.15, 1.0);
        final eyeRect = Rect.fromCenter(
          center: Offset(ex, eyeY),
          width: eyeR * 2,
          height: eyeR * 2.15 * openFactor,
        );
        canvas.drawOval(
          eyeRect,
          Paint()..color = SateKuColors.espressoBrown,
        );

        // Catchlight ganda agar mata terlihat berkilau 3D.
        if (openFactor > 0.55) {
          canvas.drawCircle(
            Offset(ex - eyeR * 0.30, eyeY - eyeR * 0.32 * openFactor),
            eyeR * 0.38,
            Paint()..color = Colors.white,
          );
          canvas.drawCircle(
            Offset(ex + eyeR * 0.32, eyeY + eyeR * 0.25 * openFactor),
            eyeR * 0.16,
            Paint()..color = Colors.white.withValues(alpha: 0.9),
          );
        }
      }
    }

    // Senyum menggemaskan.
    final mouthY = center.dy + w * 0.036;
    if (excitedMode) {
      final openMouth = Path()
        ..moveTo(center.dx - w * 0.056, mouthY - w * 0.008)
        ..quadraticBezierTo(
          center.dx,
          mouthY + w * 0.072,
          center.dx + w * 0.056,
          mouthY - w * 0.008,
        )
        ..close();
      canvas.drawPath(openMouth, Paint()..color = SateKuColors.espressoBrown);
      // Lidah kecil merah muda.
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx, mouthY + w * 0.025),
          width: w * 0.050,
          height: w * 0.026,
        ),
        Paint()..color = SateKuColors.cheekPink,
      );
      canvas.drawPath(
        openMouth,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.011
          ..color = SateKuColors.darkBrown,
      );
    } else {
      final smilePath = Path()
        ..moveTo(center.dx - w * 0.055, mouthY)
        ..quadraticBezierTo(
          center.dx,
          mouthY + w * 0.052,
          center.dx + w * 0.055,
          mouthY,
        );
      canvas.drawPath(
        smilePath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = w * 0.018
          ..color = SateKuColors.darkBrown,
      );
    }
  }

  void _drawLeftArm(Canvas canvas, double cx, double w, double h) {
    final shoulder = Offset(cx - w * 0.25, h * 0.49);
    canvas.save();
    canvas.translate(shoulder.dx, shoulder.dy);
    canvas.rotate(
      holdFoodBag ? 0.15 : (excitedMode ? -0.95 + waveAngle * 0.5 : 0.45 - waveAngle * 0.25),
    );
    _drawCapsuleLimb(
      canvas,
      length: w * 0.135,
      thickness: w * 0.044,
      directionLeft: true,
    );
    canvas.restore();
  }

  void _drawRightWavingArm(Canvas canvas, double cx, double w, double h) {
    final shoulder = Offset(cx + w * 0.25, h * 0.48);
    canvas.save();
    canvas.translate(shoulder.dx, shoulder.dy);
    // Melambai ceria menyapa pengguna!
    final baseTilt = excitedMode ? -0.85 : -0.45;
    canvas.rotate(baseTilt + waveAngle);
    _drawCapsuleLimb(
      canvas,
      length: w * 0.145,
      thickness: w * 0.044,
      directionLeft: false,
    );
    canvas.restore();
  }

  void _drawLegs(Canvas canvas, double cx, double w, double h) {
    for (final side in [-1.0, 1.0]) {
      final hip = Offset(cx + side * w * 0.095, h * 0.775);
      final legRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(hip.dx, hip.dy + h * 0.055),
          width: w * 0.052,
          height: h * 0.105,
        ),
        Radius.circular(w * 0.026),
      );
      final footRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(hip.dx + side * w * 0.018, hip.dy + h * 0.105),
          width: w * 0.082,
          height: h * 0.042,
        ),
        Radius.circular(w * 0.021),
      );

      final paint = Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFC27236), SateKuColors.darkBrown],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(legRect.outerRect);
      final outline = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.010
        ..color = SateKuColors.darkBrown;

      canvas.drawRRect(legRect, paint);
      canvas.drawRRect(legRect, outline);
      canvas.drawRRect(footRect, paint);
      canvas.drawRRect(footRect, outline);
    }
  }

  void _drawCapsuleLimb(
    Canvas canvas, {
    required double length,
    required double thickness,
    required bool directionLeft,
  }) {
    final rect = directionLeft
        ? Rect.fromLTWH(-length, -thickness * 0.5, length, thickness)
        : Rect.fromLTWH(0, -thickness * 0.5, length, thickness);
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(thickness * 0.5));

    canvas.drawRRect(
      shape,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFE58C35), SateKuColors.peanutBrown],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(rect),
    );
    canvas.drawRRect(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness * 0.22
        ..color = SateKuColors.darkBrown,
    );
  }

  void _drawFoodBox(Canvas canvas, Offset center, double w) {
    final boxW = w * 0.19;
    final boxH = w * 0.17;
    final rect = Rect.fromCenter(center: center, width: boxW, height: boxH);
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(w * 0.032));

    // Handle tas makanan kecil.
    final handle = Path()
      ..moveTo(center.dx - boxW * 0.25, rect.top)
      ..quadraticBezierTo(
        center.dx,
        rect.top - boxH * 0.45,
        center.dx + boxW * 0.25,
        rect.top,
      );
    canvas.drawPath(
      handle,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.014
        ..strokeCap = StrokeCap.round
        ..color = SateKuColors.darkBrown,
    );

    canvas.drawRRect(
      shape,
      Paint()
        ..shader = const LinearGradient(
          colors: [SateKuColors.goldenYellow, SateKuColors.satayOrange],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(rect),
    );
    canvas.drawRRect(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.012
        ..color = SateKuColors.darkBrown,
    );

    // Strip krem kecil dekorasi kotak.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx, center.dy + boxH * 0.04),
          width: boxW * 0.56,
          height: boxH * 0.24,
        ),
        Radius.circular(w * 0.012),
      ),
      Paint()..color = SateKuColors.cream,
    );
  }

  @override
  bool shouldRepaint(covariant _SatayMascotPainter oldDelegate) {
    return oldDelegate.blink != blink ||
        oldDelegate.waveAngle != waveAngle ||
        oldDelegate.excitedMode != excitedMode ||
        oldDelegate.holdFoodBag != holdFoodBag;
  }
}
