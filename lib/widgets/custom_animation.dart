import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Palet warna identitas merek **SateKu**.
class SateKuColors {
  SateKuColors._();

  static const Color darkBrown = Color(0xFF542A16);
  static const Color espressoBrown = Color(0xFF3A1B0C);
  static const Color satayOrange = Color(0xFFF28C28);
  static const Color deepOrange = Color(0xFFD96B16);
  static const Color goldenYellow = Color(0xFFFFC857);
  static const Color warmGold = Color(0xFFFFB22E);
  static const Color cream = Color(0xFFFFF3DF);
  static const Color softCream = Color(0xFFFFFAF0);
  static const Color peanutBrown = Color(0xFF9B572C);
  static const Color roastedBrown = Color(0xFF753B19);
  static const Color textSecondary = Color(0xFF8B6B55);
  static const Color softOrangeBorder = Color(0xFFF2D2B0);
  static const Color warmTint = Color(0xFFFFE8C7);
  static const Color errorRust = Color(0xFFB8421B);
  static const Color errorTint = Color(0xFFFFECE5);
  static const Color cheekPink = Color(0xFFFF8FAB);
  static const Color skewerWood = Color(0xFFE6BE8A);
  static const Color skewerShadow = Color(0xFFC29055);

  /// Gradien tombol utama oranye ke cokelat saus kacang.
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [satayOrange, peanutBrown],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Gradien header pelanggan (oranye → cokelat saus kacang).
  static const LinearGradient headerGradient = LinearGradient(
    colors: [satayOrange, deepOrange, peanutBrown],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Gradien header & panel admin (cokelat gelap → cokelat saus kacang → oranye).
  static const LinearGradient adminHeaderGradient = LinearGradient(
    colors: [darkBrown, peanutBrown, satayOrange],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Gradien banner promo (kuning keemasan → oranye).
  static const LinearGradient bannerGradient = LinearGradient(
    colors: [goldenYellow, satayOrange],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

/// Tombol pill bergradien dengan efek tekan elastis (scale animation).
class BouncyPressButton extends StatefulWidget {
  const BouncyPressButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.height = 54,
    this.gradient = const LinearGradient(
      colors: [SateKuColors.satayOrange, SateKuColors.deepOrange],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    this.borderRadius = 999,
    this.padding = const EdgeInsets.symmetric(horizontal: 28),
    this.boxShadow,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final double height;
  final Gradient gradient;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final List<BoxShadow>? boxShadow;

  @override
  State<BouncyPressButton> createState() => _BouncyPressButtonState();
}

class _BouncyPressButtonState extends State<BouncyPressButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 110),
      reverseDuration: const Duration(milliseconds: 180),
      lowerBound: 0,
      upperBound: 1,
    );
    _scale = Tween<double>(begin: 1.0, end: 0.93).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeOutBack,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails _) {
    if (widget.onPressed == null) return;
    _controller.forward();
  }

  void _handleTapUp(TapUpDetails _) {
    if (widget.onPressed == null) return;
    _controller.reverse();
  }

  void _handleTapCancel() {
    if (widget.onPressed == null) return;
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;

    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      onTap: widget.onPressed,
      child: ScaleTransition(
        scale: _scale,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: widget.height,
          padding: widget.padding,
          decoration: BoxDecoration(
            gradient: enabled ? widget.gradient : null,
            color: enabled ? null : const Color(0xFFDCCBB8),
            borderRadius: BorderRadius.circular(widget.borderRadius),
            boxShadow: enabled
                ? (widget.boxShadow ??
                    [
                      BoxShadow(
                        color: SateKuColors.satayOrange.withValues(alpha: 0.36),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ])
                : null,
          ),
          alignment: Alignment.center,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Efek muncul dengan zoom halus dilanjutkan gerakan mengambang pelan.
class FloatingEntryWidget extends StatefulWidget {
  const FloatingEntryWidget({
    super.key,
    required this.child,
    this.amplitude = 7.0,
    this.floatDuration = const Duration(milliseconds: 2800),
    this.entryDuration = const Duration(milliseconds: 700),
    this.phaseOffset = 0.0,
  });

  final Widget child;
  final double amplitude;
  final Duration floatDuration;
  final Duration entryDuration;
  final double phaseOffset;

  @override
  State<FloatingEntryWidget> createState() => _FloatingEntryWidgetState();
}

class _FloatingEntryWidgetState extends State<FloatingEntryWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _floatController;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: widget.floatDuration,
    )..repeat();
  }

  @override
  void dispose() {
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.82, end: 1.0),
      duration: widget.entryDuration,
      curve: Curves.easeOutBack,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: AnimatedOpacity(
            opacity: ((scale - 0.82) / 0.18).clamp(0.0, 1.0),
            duration: const Duration(milliseconds: 260),
            child: child,
          ),
        );
      },
      child: AnimatedBuilder(
        animation: _floatController,
        builder: (context, child) {
          final dy = math.sin(
                (_floatController.value * 2 * math.pi) + widget.phaseOffset,
              ) *
              widget.amplitude;
          return Transform.translate(
            offset: Offset(0, dy),
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}

/// Masuk dari arah tertentu (offset awal) dengan fade + curve lembut.
class DirectionalSlideFade extends StatelessWidget {
  const DirectionalSlideFade({
    super.key,
    required this.child,
    this.beginOffset = const Offset(0, 32),
    this.duration = const Duration(milliseconds: 650),
    this.delay = Duration.zero,
    this.curve = Curves.easeOutCubic,
  });

  final Widget child;
  final Offset beginOffset;
  final Duration duration;
  final Duration delay;
  final Curve curve;

  @override
  Widget build(BuildContext context) {
    final totalMs = duration.inMilliseconds + delay.inMilliseconds;
    final startInterval = delay.inMilliseconds / (totalMs == 0 ? 1 : totalMs);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: totalMs == 0 ? 1 : totalMs),
      curve: Interval(startInterval.clamp(0.0, 0.9), 1.0, curve: curve),
      builder: (context, t, child) {
        final offset = Offset.lerp(beginOffset, Offset.zero, t) ?? Offset.zero;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: offset,
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Indikator halaman onboarding berupa titik-titik animasi elastis.
class AnimatedDotIndicator extends StatelessWidget {
  const AnimatedDotIndicator({
    super.key,
    required this.count,
    required this.currentIndex,
    this.activeColor = SateKuColors.satayOrange,
    this.inactiveColor = const Color(0xFFDCC3A8),
  });

  final int count;
  final int currentIndex;
  final Color activeColor;
  final Color inactiveColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(width: 7),
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            width: i == currentIndex ? 28 : 8,
            height: 8,
            decoration: BoxDecoration(
              gradient: i == currentIndex
                  ? const LinearGradient(
                      colors: [
                        SateKuColors.goldenYellow,
                        SateKuColors.satayOrange,
                      ],
                    )
                  : null,
              color: i == currentIndex ? null : inactiveColor,
              borderRadius: BorderRadius.circular(999),
              boxShadow: i == currentIndex
                  ? [
                      BoxShadow(
                        color: activeColor.withValues(alpha: 0.35),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
          ),
        ],
      ],
    );
  }
}

/// Indikator loading kustom bernuansa bara & tusuk sate untuk Splash Screen.
class SateKuLoadingBar extends StatefulWidget {
  const SateKuLoadingBar({
    super.key,
    this.width = 160,
    this.height = 6,
  });

  final double width;
  final double height;

  @override
  State<SateKuLoadingBar> createState() => _SateKuLoadingBarState();
}

class _SateKuLoadingBarState extends State<SateKuLoadingBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final progress = _controller.value;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Transform.translate(
                      offset: Offset(
                        0,
                        -4 *
                            math.sin(
                              (progress * 2 * math.pi) - (i * 0.85),
                            ).clamp(0.0, 1.0),
                      ),
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i == 1
                              ? SateKuColors.goldenYellow
                              : SateKuColors.cream.withValues(alpha: 0.9),
                          boxShadow: [
                            BoxShadow(
                              color: SateKuColors.goldenYellow
                                  .withValues(alpha: 0.55),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: widget.width,
                height: widget.height,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Align(
                  alignment: Alignment(-1 + (progress * 2), 0),
                  child: FractionallySizedBox(
                    widthFactor: 0.42,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            SateKuColors.satayOrange,
                            SateKuColors.goldenYellow,
                            SateKuColors.cream,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color:
                                SateKuColors.goldenYellow.withValues(alpha: 0.6),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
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
