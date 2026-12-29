import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/widgets/custom_animation.dart';
import 'package:flutter_kelompok_keren/widgets/satay_mascot.dart';

/// Jenis tampilan ilustrasi unik untuk masing-masing halaman onboarding.
enum OnboardingVariant {
  happySatay,
  varietyFlavors,
  easyOrdering,
}

/// Konten satu halaman onboarding **SateKu** dengan ilustrasi, animasi masuk,
/// dan tipografi khas startup kuliner modern.
class OnboardingPageContent extends StatelessWidget {
  const OnboardingPageContent({
    super.key,
    required this.variant,
    required this.badgeText,
    required this.title,
    required this.description,
    required this.isActive,
  });

  final OnboardingVariant variant;
  final String badgeText;
  final String title;
  final String description;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    // Key berubah saat halaman aktif kembali agar animasi masuk terasa segar.
    final contentKey = ValueKey('${variant.name}-$isActive');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Expanded(
            flex: 11,
            child: Center(
              child: KeyedSubtree(
                key: contentKey,
                child: _buildIllustration(context),
              ),
            ),
          ),
          Expanded(
            flex: 6,
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DirectionalSlideFade(
                    key: ValueKey('badge-${variant.name}-$isActive'),
                    beginOffset: const Offset(0, 14),
                    duration: const Duration(milliseconds: 450),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: SateKuColors.goldenYellow.withValues(alpha: 0.32),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color:
                              SateKuColors.satayOrange.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        badgeText,
                        style: const TextStyle(
                          color: SateKuColors.darkBrown,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  DirectionalSlideFade(
                    key: ValueKey('title-${variant.name}-$isActive'),
                    beginOffset: const Offset(0, 22),
                    duration: const Duration(milliseconds: 520),
                    delay: const Duration(milliseconds: 70),
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: SateKuColors.darkBrown,
                        fontSize: 27,
                        fontWeight: FontWeight.w900,
                        height: 1.16,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DirectionalSlideFade(
                    key: ValueKey('desc-${variant.name}-$isActive'),
                    beginOffset: const Offset(0, 18),
                    duration: const Duration(milliseconds: 520),
                    delay: const Duration(milliseconds: 140),
                    child: Text(
                      description,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: SateKuColors.peanutBrown.withValues(alpha: 0.92),
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIllustration(BuildContext context) {
    switch (variant) {
      case OnboardingVariant.happySatay:
        return const _PageOneIllustration();
      case OnboardingVariant.varietyFlavors:
        return const _PageTwoIllustration();
      case OnboardingVariant.easyOrdering:
        return const _PageThreeIllustration();
    }
  }
}

/// HALAMAN 1: Sate ayam 3D dengan saus kacang & maskot sate tersenyum
/// (efek zoom + floating).
class _PageOneIllustration extends StatelessWidget {
  const _PageOneIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 310,
      height: 300,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Lingkaran dekorasi belakang.
          Container(
            width: 248,
            height: 248,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  SateKuColors.goldenYellow.withValues(alpha: 0.55),
                  SateKuColors.satayOrange.withValues(alpha: 0.22),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          // Kartu foto sate ayam lokal miring lembut di belakang kanan.
          Positioned(
            right: 8,
            bottom: 34,
            child: FloatingEntryWidget(
              amplitude: 6,
              phaseOffset: 1.1,
              entryDuration: const Duration(milliseconds: 800),
              child: Transform.rotate(
                angle: 0.12,
                child: const _FoodPolaroidCard(
                  assetPath: 'assets/images/sate_ayam.jpg',
                  label: 'Sate Ayam',
                  size: 112,
                ),
              ),
            ),
          ),
          // Pill highlight bumbu kacang.
          const Positioned(
            left: 6,
            top: 42,
            child: FloatingEntryWidget(
              amplitude: 5,
              phaseOffset: 2.3,
              child: _FloatingInfoPill(
                icon: Icons.auto_awesome_rounded,
                label: 'Bumbu Kacang',
                color: SateKuColors.satayOrange,
              ),
            ),
          ),
          // Maskot utama 3D dengan animasi zoom + floating.
          const Positioned(
            left: 16,
            bottom: 0,
            child: FloatingEntryWidget(
              amplitude: 8,
              entryDuration: Duration(milliseconds: 680),
              child: SatayMascot(
                size: 196,
                showGlow: true,
                showSteam: true,
              ),
            ),
          ),
          // Rating chip kecil.
          const Positioned(
            left: 18,
            bottom: 24,
            child: FloatingEntryWidget(
              amplitude: 4,
              phaseOffset: 0.5,
              child: _FloatingInfoPill(
                icon: Icons.star_rounded,
                label: '4.9 Favorit',
                color: SateKuColors.warmGold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// HALAMAN 2: Beberapa jenis sate masuk dari arah berbeda secara smooth.
class _PageTwoIllustration extends StatelessWidget {
  const _PageTwoIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 320,
      height: 300,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: SateKuColors.satayOrange.withValues(alpha: 0.14),
            ),
          ),
          // Kartu kiri atas: Sate Ayam (masuk dari kiri).
          Positioned(
            left: 10,
            top: 16,
            child: DirectionalSlideFade(
              beginOffset: const Offset(-75, -20),
              duration: const Duration(milliseconds: 680),
              child: Transform.rotate(
                angle: -0.10,
                child: const _FoodPolaroidCard(
                  assetPath: 'assets/images/sate_ayam.jpg',
                  label: 'Sate Ayam',
                  size: 112,
                ),
              ),
            ),
          ),
          // Kartu kanan atas: Sate Kambing (masuk dari kanan).
          Positioned(
            right: 10,
            top: 24,
            child: DirectionalSlideFade(
              beginOffset: const Offset(75, -18),
              duration: const Duration(milliseconds: 700),
              delay: const Duration(milliseconds: 80),
              child: Transform.rotate(
                angle: 0.10,
                child: const _FoodPolaroidCard(
                  assetPath: 'assets/images/sate_kambing.jpg',
                  label: 'Sate Kambing',
                  size: 116,
                ),
              ),
            ),
          ),
          // Kartu bawah tengah: Ayam Bakar / Menu Favorit (masuk dari bawah).
          const Positioned(
            bottom: 24,
            child: DirectionalSlideFade(
              beginOffset: Offset(0, 80),
              duration: Duration(milliseconds: 720),
              delay: Duration(milliseconds: 140),
              child: _FoodPolaroidCard(
                assetPath: 'assets/images/ayam_bakar.jpg',
                label: 'Menu Favorit',
                size: 122,
              ),
            ),
          ),
          // Chip Sate Taichan di kiri bawah.
          const Positioned(
            left: 8,
            bottom: 66,
            child: DirectionalSlideFade(
              beginOffset: Offset(-60, 10),
              duration: Duration(milliseconds: 600),
              delay: Duration(milliseconds: 220),
              child: _FloatingInfoPill(
                icon: Icons.local_fire_department_rounded,
                label: 'Sate Taichan',
                color: SateKuColors.deepOrange,
              ),
            ),
          ),
          // Maskot mini mengintip ceria dari kanan bawah.
          const Positioned(
            right: 2,
            bottom: 8,
            child: DirectionalSlideFade(
              beginOffset: Offset(50, 50),
              duration: Duration(milliseconds: 700),
              delay: Duration(milliseconds: 260),
              child: SatayMascot(
                size: 92,
                showGlow: false,
                showSteam: false,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// HALAMAN 3: Maskot sate melompat bahagia sambil mengangkat tangan & membawa
/// makanan pesanan.
class _PageThreeIllustration extends StatelessWidget {
  const _PageThreeIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 310,
      height: 300,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 246,
            height: 246,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  SateKuColors.goldenYellow.withValues(alpha: 0.62),
                  SateKuColors.satayOrange.withValues(alpha: 0.16),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          // Alur langkah kecil mengambang.
          const Positioned(
            left: 4,
            top: 38,
            child: DirectionalSlideFade(
              beginOffset: Offset(-40, 0),
              duration: Duration(milliseconds: 560),
              delay: Duration(milliseconds: 100),
              child: _FloatingInfoPill(
                icon: Icons.touch_app_rounded,
                label: 'Pilih Cepat',
                color: SateKuColors.satayOrange,
              ),
            ),
          ),
          const Positioned(
            right: 4,
            top: 72,
            child: DirectionalSlideFade(
              beginOffset: Offset(40, 0),
              duration: Duration(milliseconds: 560),
              delay: Duration(milliseconds: 180),
              child: _FloatingInfoPill(
                icon: Icons.check_circle_rounded,
                label: 'Siap Dinikmati',
                color: Color(0xFF1A7F44),
              ),
            ),
          ),
          const Positioned(
            right: 12,
            bottom: 34,
            child: FloatingEntryWidget(
              amplitude: 6,
              phaseOffset: 1.7,
              child: _FoodPolaroidCard(
                assetPath: 'assets/images/es_teh.jpg',
                label: 'Paket Hemat',
                size: 86,
              ),
            ),
          ),
          // Maskot melompat gembira & membawa kotak makanan.
          const FloatingEntryWidget(
            amplitude: 9,
            entryDuration: Duration(milliseconds: 650),
            child: SatayMascot(
              size: 205,
              excitedMode: true,
              holdFoodBag: true,
              showGlow: true,
              showSteam: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _FoodPolaroidCard extends StatelessWidget {
  const _FoodPolaroidCard({
    required this.assetPath,
    required this.label,
    required this.size,
  });

  final String assetPath;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: SateKuColors.goldenYellow.withValues(alpha: 0.65),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: SateKuColors.darkBrown.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: size - 12,
              height: size * 0.72,
              child: Image.asset(
                assetPath,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: SateKuColors.cream,
                  child: const Icon(
                    Icons.local_fire_department_rounded,
                    color: SateKuColors.satayOrange,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: SateKuColors.darkBrown,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingInfoPill extends StatelessWidget {
  const _FloatingInfoPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: SateKuColors.darkBrown.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: SateKuColors.darkBrown,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
