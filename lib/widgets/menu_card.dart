import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/models/menu_model.dart';

/// Kartu tampilan satu item menu bergaya kartu putih membulat merah-putih-kuning.
///
/// Menampilkan `imageUrl` (dengan fallback ikon kategori bila kosong/gagal),
/// rating + jumlah ulasan, badge Populer/Rekomendasi, status ketersediaan, dan
/// meneruskan aksi tambah ke `onAddToCart` (dinonaktifkan saat habis).
class MenuCard extends StatelessWidget {
  const MenuCard({
    super.key,
    required this.menu,
    required this.quantityInCart,
    required this.onAddToCart,
    this.showAddButton = true,
  });

  final MenuModel menu;
  final int quantityInCart;
  final VoidCallback onAddToCart;
  final bool showAddButton;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final available = menu.isTersedia;
    final categoryStyle = _CategoryVisualStyle.fromCategory(menu.kategori);

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outline),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4B3728).withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Opacity(
        opacity: available ? 1.0 : 0.68,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _MenuThumbnail(
                menu: menu,
                style: categoryStyle,
                isAvailable: available,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            menu.namaMenu,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: colors.onSurface,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _AvailabilityBadge(isAvailable: available),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          menu.kategori,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: categoryStyle.accentColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (menu.rating > 0)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 13.5,
                                color: Color(0xFFF59F00),
                              ),
                              const SizedBox(width: 2),
                              Text(
                                menu.reviewCount > 0
                                    ? '${menu.ratingFormatted} (${menu.reviewCount})'
                                    : menu.ratingFormatted,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colors.onSurface,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        if (menu.isPopular)
                          const _TagPill(
                            label: 'Populer',
                            backgroundColor: Color(0xFFFFF4D1),
                            textColor: Color(0xFF7A5300),
                          ),
                        if (!menu.isPopular && menu.isRecommended)
                          const _TagPill(
                            label: 'Rekomendasi',
                            backgroundColor: Color(0xFFFFE8C7),
                            textColor: Color(0xFF542A16),
                          ),
                        if (quantityInCart > 0)
                          _TagPill(
                            label: '$quantityInCart dipilih',
                            backgroundColor: colors.secondaryContainer,
                            textColor: const Color(0xFF7A5300),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      menu.deskripsi.isNotEmpty
                          ? menu.deskripsi
                          : 'Menu pilihan Warung Sate Ayam Annie.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.32,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            menu.hargaFormatted,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (showAddButton)
                          available
                              ? Material(
                                  color: colors.primary,
                                  shape: const CircleBorder(),
                                  child: InkWell(
                                    onTap: onAddToCart,
                                    customBorder: const CircleBorder(),
                                    child: const SizedBox(
                                      width: 34,
                                      height: 34,
                                      child: Icon(
                                        Icons.add_rounded,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                )
                              : Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEBE6E0),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'Habis',
                                    style: TextStyle(
                                      color: colors.onSurfaceVariant,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                      ],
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

/// Thumbnail menu reusable (dipakai juga oleh kartu Beranda).
///
/// Urutan tampilan gambar:
/// 1. `imageUrl` dari Firestore (`Image.network`) jika valid.
/// 2. Fallback aset lokal (`assets/images/*.jpg`) jika `imageUrl` kosong atau
///    gagal dimuat.
/// 3. Fallback ikon kategori jika aset lokal tidak tersedia.
class MenuThumbnail extends StatelessWidget {
  const MenuThumbnail({
    super.key,
    required this.menu,
    this.width = 78,
    this.height = 78,
    this.borderRadius = 16,
    this.iconSize = 34,
  });

  final MenuModel menu;
  final double width;
  final double height;
  final double borderRadius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final style = _CategoryVisualStyle.fromCategory(menu.kategori);
    return _MenuThumbnail(
      menu: menu,
      style: style,
      isAvailable: menu.isTersedia,
      width: width,
      height: height,
      borderRadius: borderRadius,
      iconSize: iconSize,
    );
  }
}

class _MenuThumbnail extends StatelessWidget {
  const _MenuThumbnail({
    required this.menu,
    required this.style,
    required this.isAvailable,
    this.width = 78,
    this.height = 78,
    this.borderRadius = 16,
    this.iconSize = 34,
  });

  final MenuModel menu;
  final _CategoryVisualStyle style;
  final bool isAvailable;
  final double width;
  final double height;
  final double borderRadius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final iconFallback = Center(
      child: Icon(
        style.icon,
        color: isAvailable ? style.accentColor : const Color(0xFF9C938B),
        size: iconSize,
      ),
    );

    final assetPath = menu.localAssetPath;
    final localFallback = assetPath != null
        ? Image.asset(
            assetPath,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => iconFallback,
          )
        : iconFallback;

    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isAvailable ? style.backgroundColor : const Color(0xFFEEEAE6),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: isAvailable
              ? style.accentColor.withValues(alpha: 0.25)
              : const Color(0xFFDDD6CF),
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (menu.hasValidImageUrl)
            Image.network(
              menu.imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => localFallback,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return localFallback;
              },
            )
          else
            localFallback,
          if (!isAvailable)
            Positioned(
              left: 0,
              right: 0,
              bottom: 6,
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: const Color(0xFF9B572C),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'HABIS',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  const _TagPill({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: textColor,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _AvailabilityBadge extends StatelessWidget {
  const _AvailabilityBadge({required this.isAvailable});

  final bool isAvailable;

  @override
  Widget build(BuildContext context) {
    final bgColor =
        isAvailable ? const Color(0xFFE6F6EC) : const Color(0xFFFFECE5);
    final textColor =
        isAvailable ? const Color(0xFF1A7F44) : const Color(0xFFB8421B);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isAvailable ? 'Tersedia' : 'Habis',
        style: TextStyle(
          color: textColor,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CategoryVisualStyle {
  const _CategoryVisualStyle({
    required this.icon,
    required this.accentColor,
    required this.backgroundColor,
  });

  final IconData icon;
  final Color accentColor;
  final Color backgroundColor;

  factory _CategoryVisualStyle.fromCategory(String category) {
    switch (category) {
      case MenuModel.kategoriUtama:
        return const _CategoryVisualStyle(
          icon: Icons.local_fire_department_rounded,
          accentColor: Color(0xFFF28C28),
          backgroundColor: Color(0xFFFFE8C7),
        );
      case MenuModel.kategoriPendamping:
        return const _CategoryVisualStyle(
          icon: Icons.rice_bowl_rounded,
          accentColor: Color(0xFF9B572C),
          backgroundColor: Color(0xFFFFF0C7),
        );
      case MenuModel.kategoriMinuman:
        return const _CategoryVisualStyle(
          icon: Icons.local_drink_rounded,
          accentColor: Color(0xFF542A16),
          backgroundColor: Color(0xFFFFF3DF),
        );
      default:
        return const _CategoryVisualStyle(
          icon: Icons.restaurant_menu_rounded,
          accentColor: Color(0xFFF28C28),
          backgroundColor: Color(0xFFFFE8C7),
        );
    }
  }
}
