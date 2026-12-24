import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/models/menu_model.dart';

/// Kartu tampilan satu item menu bergaya kartu putih membulat merah-putih-kuning.
///
/// Seluruh aksi tambah tetap meneruskan ke `onAddToCart` dan menonaktifkan
/// tombol saat `menu.isTersedia == false`.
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
              _CategoryIconBox(style: categoryStyle, isAvailable: available),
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
                    Row(
                      children: [
                        Text(
                          menu.kategori,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: categoryStyle.accentColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (quantityInCart > 0) ...[
                          const SizedBox(width: 6),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: colors.secondaryContainer,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '$quantityInCart dipilih',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF7A5300),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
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

class _CategoryIconBox extends StatelessWidget {
  const _CategoryIconBox({
    required this.style,
    required this.isAvailable,
  });

  final _CategoryVisualStyle style;
  final bool isAvailable;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 78,
      height: 78,
      decoration: BoxDecoration(
        color: isAvailable ? style.backgroundColor : const Color(0xFFEEEAE6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isAvailable
              ? style.accentColor.withValues(alpha: 0.25)
              : const Color(0xFFDDD6CF),
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            style.icon,
            color: isAvailable ? style.accentColor : const Color(0xFF9C938B),
            size: 34,
          ),
          if (!isAvailable)
            Positioned(
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xFFC92A2A),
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
        ],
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
        isAvailable ? const Color(0xFFE6F6EC) : const Color(0xFFFDECEC);
    final textColor =
        isAvailable ? const Color(0xFF1A7F44) : const Color(0xFFC92A2A);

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
          accentColor: Color(0xFFC92A2A),
          backgroundColor: Color(0xFFFDECEC),
        );
      case MenuModel.kategoriPendamping:
        return const _CategoryVisualStyle(
          icon: Icons.rice_bowl_rounded,
          accentColor: Color(0xFFC47A00),
          backgroundColor: Color(0xFFFFF4D1),
        );
      case MenuModel.kategoriMinuman:
        return const _CategoryVisualStyle(
          icon: Icons.local_drink_rounded,
          accentColor: Color(0xFF0E7490),
          backgroundColor: Color(0xFFE6F5F9),
        );
      default:
        return const _CategoryVisualStyle(
          icon: Icons.restaurant_menu_rounded,
          accentColor: Color(0xFFC92A2A),
          backgroundColor: Color(0xFFFDECEC),
        );
    }
  }
}
