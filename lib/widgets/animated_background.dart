import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/widgets/custom_animation.dart';

/// Latar belakang animasi abstrak untuk Splash Screen & Onboarding **SateKu**.
///
/// - `isSplashStyle == true`: gradasi hangat Dark Brown → Peanut Brown →
///   Satay Orange dengan partikel bara lembut & gelombang organik.
/// - `isSplashStyle == false`: latar Cream bersih `#FFF3DF` dengan dekorasi
///   abstrak Golden Yellow & Satay Orange yang bergerak sangat halus.
class AnimatedSateKuBackground extends StatefulWidget {
  const AnimatedSateKuBackground({
    super.key,
    required this.child,
    this.isSplashStyle = false,
  });

  final Widget child;
  final bool isSplashStyle;

  @override
  State<AnimatedSateKuBackground> createState() =>
      _AnimatedSateKuBackgroundState();
}

class _AnimatedSateKuBackgroundState extends State<AnimatedSateKuBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: widget.isSplashStyle
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  SateKuColors.espressoBrown,
                  SateKuColors.darkBrown,
                  SateKuColors.peanutBrown,
                  SateKuColors.satayOrange,
                ],
                stops: [0.0, 0.34, 0.72, 1.0],
              )
            : const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  SateKuColors.softCream,
                  SateKuColors.cream,
                  Color(0xFFFFEAD0),
                ],
              ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return CustomPaint(
                    painter: widget.isSplashStyle
                        ? _SplashBackdropPainter(progress: _controller.value)
                        : _OnboardingBackdropPainter(
                            progress: _controller.value,
                          ),
                  );
                },
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _SplashBackdropPainter extends CustomPainter {
  const _SplashBackdropPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final a = progress * 2 * math.pi;

    // Lingkaran aura besar bergerak lambat.
    canvas.drawCircle(
      Offset(
        size.width * (0.18 + 0.05 * math.sin(a)),
        size.height * (0.20 + 0.03 * math.cos(a)),
      ),
      size.width * 0.44,
      Paint()
        ..color = SateKuColors.goldenYellow.withValues(alpha: 0.11)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 48),
    );

    canvas.drawCircle(
      Offset(
        size.width * (0.85 - 0.04 * math.cos(a)),
        size.height * (0.76 + 0.03 * math.sin(a)),
      ),
      size.width * 0.48,
      Paint()
        ..color = SateKuColors.satayOrange.withValues(alpha: 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 54),
    );

    // Gelombang lembut bagian bawah.
    final wavePath = Path()
      ..moveTo(0, size.height * 0.80)
      ..quadraticBezierTo(
        size.width * 0.30,
        size.height * (0.75 + 0.018 * math.sin(a)),
        size.width * 0.62,
        size.height * 0.82,
      )
      ..quadraticBezierTo(
        size.width * 0.85,
        size.height * (0.86 - 0.015 * math.cos(a)),
        size.width,
        size.height * 0.78,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      wavePath,
      Paint()..color = SateKuColors.darkBrown.withValues(alpha: 0.24),
    );

    // Partikel bara & kilau kecil naik perlahan.
    const sparks = [
      (x: 0.14, phase: 0.05, r: 3.4),
      (x: 0.28, phase: 0.38, r: 2.6),
      (x: 0.45, phase: 0.72, r: 3.0),
      (x: 0.64, phase: 0.21, r: 3.8),
      (x: 0.78, phase: 0.56, r: 2.5),
      (x: 0.88, phase: 0.84, r: 3.2),
      (x: 0.22, phase: 0.90, r: 2.2),
      (x: 0.72, phase: 0.44, r: 2.8),
    ];

    for (final spark in sparks) {
      final t = (progress + spark.phase) % 1.0;
      final y = size.height * (0.95 - t * 0.88);
      final x = size.width * spark.x + math.sin(t * math.pi * 4) * 10;
      final fade = (t / 0.2).clamp(0.0, 1.0) * ((1 - t) / 0.3).clamp(0.0, 1.0);

      canvas.drawCircle(
        Offset(x, y),
        spark.r,
        Paint()
          ..color = SateKuColors.goldenYellow.withValues(alpha: fade * 0.65),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SplashBackdropPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _OnboardingBackdropPainter extends CustomPainter {
  const _OnboardingBackdropPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final a = progress * 2 * math.pi;

    // Blob kuning emas di sudut kanan atas.
    canvas.drawCircle(
      Offset(
        size.width * (0.90 + 0.04 * math.sin(a)),
        size.height * (0.12 + 0.025 * math.cos(a)),
      ),
      size.width * 0.38,
      Paint()
        ..color = SateKuColors.goldenYellow.withValues(alpha: 0.26)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26),
    );

    // Blob oranye lembut di sisi kiri tengah.
    canvas.drawCircle(
      Offset(
        size.width * (0.06 - 0.03 * math.cos(a)),
        size.height * (0.38 + 0.03 * math.sin(a)),
      ),
      size.width * 0.32,
      Paint()
        ..color = SateKuColors.satayOrange.withValues(alpha: 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28),
    );

    // Lengkung abstrak bawah untuk mempertegas area tombol.
    final bottomCurve = Path()
      ..moveTo(0, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.50,
        size.height * (0.67 + 0.015 * math.sin(a)),
        size.width,
        size.height * 0.73,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      bottomCurve,
      Paint()..color = Colors.white.withValues(alpha: 0.52),
    );

    // Titik-titik dekoratif kecil mengambang.
    const dots = [
      (x: 0.14, y: 0.16, r: 5.0, c: SateKuColors.satayOrange),
      (x: 0.82, y: 0.28, r: 4.0, c: SateKuColors.peanutBrown),
      (x: 0.20, y: 0.56, r: 6.0, c: SateKuColors.goldenYellow),
      (x: 0.86, y: 0.52, r: 4.5, c: SateKuColors.satayOrange),
    ];

    for (var i = 0; i < dots.length; i++) {
      final dot = dots[i];
      final dy = math.sin(a + i * 1.4) * 6;
      canvas.drawCircle(
        Offset(size.width * dot.x, size.height * dot.y + dy),
        dot.r,
        Paint()..color = dot.c.withValues(alpha: 0.35),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OnboardingBackdropPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
