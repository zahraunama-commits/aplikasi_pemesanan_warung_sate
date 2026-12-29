import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/widgets/animated_background.dart';
import 'package:flutter_kelompok_keren/widgets/custom_animation.dart';
import 'package:flutter_kelompok_keren/widgets/satay_mascot.dart';

/// Splash Screen premium **SateKu** berdurasi ~3 detik dengan animasi masuk
/// maskot 3D (scale + fade), gerak hidup penuh (bounce, wobble, blink, wave,
/// steam, glow), wordmark beranimasi, tagline, dan custom loading bar.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.onFinished,
    this.duration = const Duration(milliseconds: 3000),
  });

  /// Dipanggil otomatis setelah durasi splash selesai agar langsung bertransisi
  /// halus menuju OnboardingScreen tanpa menghambat inisialisasi aplikasi.
  final VoidCallback onFinished;
  final Duration duration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _introController;
  late final Animation<double> _mascotScale;
  late final Animation<double> _mascotFade;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _taglineFade;
  late final Animation<double> _loaderFade;

  Timer? _navigationTimer;
  bool _hasFinished = false;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    );

    _mascotScale = Tween<double>(begin: 0.45, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.58, curve: Curves.easeOutBack),
      ),
    );
    _mascotFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
      ),
    );
    _titleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.32, 0.72, curve: Curves.easeOut),
      ),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.32, 0.75, curve: Curves.easeOutCubic),
      ),
    );
    _taglineFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.55, 0.90, curve: Curves.easeOut),
      ),
    );
    _loaderFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.70, 1.0, curve: Curves.easeOut),
      ),
    );

    _introController.forward();
    _navigationTimer = Timer(widget.duration, _finishSplash);
  }

  void _finishSplash() {
    if (_hasFinished || !mounted) return;
    _hasFinished = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _introController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SateKuColors.darkBrown,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finishSplash,
        child: AnimatedSateKuBackground(
          isSplashStyle: true,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: Column(
                children: [
                  const Spacer(flex: 3),

                  // Maskot sate 3D utama dengan Hero + Scale & Fade In.
                  AnimatedBuilder(
                    animation: _introController,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _mascotFade.value,
                        child: Transform.scale(
                          scale: _mascotScale.value,
                          child: child,
                        ),
                      );
                    },
                    child: const SatayMascot(
                      size: 215,
                      showGlow: true,
                      showSteam: true,
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Wordmark SateKu dengan animasi slide + fade.
                  FadeTransition(
                    opacity: _titleFade,
                    child: SlideTransition(
                      position: _titleSlide,
                      child: ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          colors: [
                            SateKuColors.cream,
                            SateKuColors.goldenYellow,
                            SateKuColors.cream,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ).createShader(bounds),
                        child: const Text(
                          'SateKu',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 46,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1.0,
                            height: 1.05,
                            shadows: [
                              Shadow(
                                color: Color(0x663A1B0C),
                                blurRadius: 16,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Tagline dalam kapsul lembut.
                  FadeTransition(
                    opacity: _taglineFade,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: SateKuColors.darkBrown.withValues(alpha: 0.36),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color:
                              SateKuColors.goldenYellow.withValues(alpha: 0.42),
                        ),
                      ),
                      child: const Text(
                        'Sate Lezat, Mood Meningkat!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: SateKuColors.cream,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.25,
                        ),
                      ),
                    ),
                  ),

                  const Spacer(flex: 3),

                  // Loading indicator custom di bagian bawah.
                  FadeTransition(
                    opacity: _loaderFade,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SateKuLoadingBar(width: 170),
                        const SizedBox(height: 12),
                        Text(
                          'Menyiapkan sate hangat untukmu...',
                          style: TextStyle(
                            color: SateKuColors.cream.withValues(alpha: 0.78),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
