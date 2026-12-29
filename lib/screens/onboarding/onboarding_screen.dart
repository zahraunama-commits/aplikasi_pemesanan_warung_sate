import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/screens/onboarding/onboarding_page.dart';
import 'package:flutter_kelompok_keren/widgets/animated_background.dart';
import 'package:flutter_kelompok_keren/widgets/custom_animation.dart';

/// Layar Onboarding 3 halaman **SateKu** dengan transisi `PageView` mulus,
/// latar dekorasi bergerak, animated dots, tombol **Lewati**, dan tombol
/// gradasi pill **Selanjutnya** → **Mulai Sekarang**.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onFinished,
  });

  /// Dipanggil saat pengguna menekan **Lewati** atau **Mulai Sekarang** untuk
  /// lanjut ke alur Login/Register.
  final VoidCallback onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const _pages = <({
    OnboardingVariant variant,
    String badgeText,
    String title,
    String description,
  })>[
    (
      variant: OnboardingVariant.happySatay,
      badgeText: 'SateKu Favorit',
      title: 'Sate Enak, Bikin Bahagia!',
      description:
          'Nikmati kelezatan sate favoritmu dengan rasa yang menggugah selera.',
    ),
    (
      variant: OnboardingVariant.varietyFlavors,
      badgeText: 'Pilihan Lengkap',
      title: 'Banyak Rasa, Banyak Pilihan!',
      description:
          'Temukan berbagai pilihan sate ayam, sate kambing, sate taichan, '
          'dan menu favorit lainnya.',
    ),
    (
      variant: OnboardingVariant.easyOrdering,
      badgeText: 'Praktis & Cepat',
      title: 'Pesan Mudah, Makan Nikmat!',
      description:
          'Pesan sate kesukaanmu kapan saja dengan proses pemesanan yang praktis.',
    ),
  ];

  bool get _isLastPage => _currentPage == _pages.length - 1;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _handleNext() {
    if (_isLastPage) {
      widget.onFinished();
      return;
    }

    _pageController.nextPage(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SateKuColors.cream,
      body: AnimatedSateKuBackground(
        isSplashStyle: false,
        child: SafeArea(
          child: Column(
            children: [
              // Header: Brand pill kiri & tombol Lewati kanan atas.
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color:
                              SateKuColors.satayOrange.withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.local_fire_department_rounded,
                            size: 16,
                            color: SateKuColors.satayOrange,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'SateKu',
                            style: TextStyle(
                              color: SateKuColors.darkBrown,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: widget.onFinished,
                      style: TextButton.styleFrom(
                        foregroundColor: SateKuColors.peanutBrown,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                      ),
                      child: const Text(
                        'Lewati',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Isi 3 halaman swipeable.
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _pages.length,
                  onPageChanged: (index) {
                    setState(() => _currentPage = index);
                  },
                  itemBuilder: (context, index) {
                    final page = _pages[index];
                    return OnboardingPageContent(
                      variant: page.variant,
                      badgeText: page.badgeText,
                      title: page.title,
                      description: page.description,
                      isActive: index == _currentPage,
                    );
                  },
                ),
              ),

              // Kontrol bawah: Animated dots + tombol Selanjutnya / Mulai Sekarang.
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedDotIndicator(
                      count: _pages.length,
                      currentIndex: _currentPage,
                    ),
                    const SizedBox(height: 22),
                    BouncyPressButton(
                      onPressed: _handleNext,
                      height: 56,
                      gradient: _isLastPage
                          ? const LinearGradient(
                              colors: [
                                SateKuColors.darkBrown,
                                SateKuColors.peanutBrown,
                                SateKuColors.satayOrange,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                          : const LinearGradient(
                              colors: [
                                SateKuColors.goldenYellow,
                                SateKuColors.satayOrange,
                                SateKuColors.deepOrange,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: Row(
                          key: ValueKey(_isLastPage),
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _isLastPage ? 'Mulai Sekarang' : 'Selanjutnya',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              _isLastPage
                                  ? Icons.rocket_launch_rounded
                                  : Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
