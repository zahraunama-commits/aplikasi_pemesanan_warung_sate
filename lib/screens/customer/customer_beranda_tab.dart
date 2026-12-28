import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/models/menu_model.dart';
import 'package:flutter_kelompok_keren/services/cart_service.dart';
import 'package:flutter_kelompok_keren/services/menu_service.dart';
import 'package:flutter_kelompok_keren/widgets/menu_card.dart';

/// Halaman Beranda POV Pelanggan yang terhubung real-time ke koleksi
/// Cloud Firestore `menus`.
///
/// Menampilkan:
/// - Header merah-putih-kuning/emas + kolom pencarian langsung
/// - Banner promo Warung Sate Ayam Annie & pintasan kategori
/// - Section **Menu Populer** (`isPopular == true`)
/// - Section **Rekomendasi Untukmu** (`isRecommended == true`)
/// - State loading, kosong, error lengkap dengan tombol **Muat Ulang**
class CustomerBerandaTab extends StatefulWidget {
  const CustomerBerandaTab({
    super.key,
    required this.menuService,
    required this.cartService,
    this.userName = 'Pelanggan',
    this.onCartTap,
    this.onBrowseAllMenu,
    this.onSelectCategory,
  });

  final MenuService menuService;
  final CartService cartService;
  final String userName;
  final VoidCallback? onCartTap;
  final VoidCallback? onBrowseAllMenu;
  final ValueChanged<String>? onSelectCategory;

  @override
  State<CustomerBerandaTab> createState() => _CustomerBerandaTabState();
}

class _CustomerBerandaTabState extends State<CustomerBerandaTab> {
  final TextEditingController _searchController = TextEditingController();

  late Stream<List<MenuModel>> _menuStream;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _menuStream = widget.menuService.watchMenus();
    _searchController.addListener(_handleSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_handleSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _handleSearchChanged() {
    final nextQuery = _searchController.text;
    if (nextQuery == _searchQuery) return;
    setState(() => _searchQuery = nextQuery);
  }

  void _clearSearch() {
    _searchController.clear();
  }

  Future<void> _reloadMenus() async {
    setState(() {
      _menuStream = widget.menuService.watchMenus();
    });
  }

  void _handleAddToCart(MenuModel menu) {
    final added = widget.cartService.addItem(menu);
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();

    if (!added) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${menu.namaMenu} sedang habis dan tidak dapat ditambahkan.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    messenger.showSnackBar(
      SnackBar(
        content: Text('${menu.namaMenu} ditambahkan ke keranjang.'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _BerandaRedHeader(
          userName: widget.userName,
          searchController: _searchController,
          searchQuery: _searchQuery,
          cartService: widget.cartService,
          onClearSearch: _clearSearch,
          onCartTap: widget.onCartTap,
        ),
        Expanded(
          child: StreamBuilder<List<MenuModel>>(
            stream: _menuStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const _BerandaStateFeedback(
                  customLeading: CircularProgressIndicator(),
                  title: 'Memuat beranda...',
                  message: 'Mengambil menu favorit Warung Sate Ayam Annie.',
                );
              }

              if (snapshot.hasError) {
                return _BerandaStateFeedback(
                  icon: Icons.wifi_off_rounded,
                  iconColor: colors.error,
                  title: 'Gagal Memuat Menu',
                  message: MenuService.mapErrorMessage(snapshot.error!),
                  actionLabel: 'Muat Ulang',
                  actionIcon: Icons.refresh_rounded,
                  onAction: _reloadMenus,
                );
              }

              final allMenus = snapshot.data ?? const <MenuModel>[];
              if (allMenus.isEmpty) {
                return _BerandaStateFeedback(
                  icon: Icons.restaurant_menu_rounded,
                  iconColor: colors.primary,
                  title: 'Belum Ada Menu',
                  message:
                      'Data koleksi menus masih kosong. Jalankan seed '
                      'Warung Sate Ayam Annie lalu tekan Muat Ulang.',
                  actionLabel: 'Muat Ulang',
                  actionIcon: Icons.refresh_rounded,
                  onAction: _reloadMenus,
                );
              }

              final trimmedQuery = _searchQuery.trim();
              if (trimmedQuery.isNotEmpty) {
                final results = allMenus
                    .where(
                      (menu) => menu.matchesFilter(
                        selectedCategory: MenuModel.kategoriSemua,
                        query: trimmedQuery,
                      ),
                    )
                    .toList();

                return _buildSearchResults(
                  context,
                  query: trimmedQuery,
                  results: results,
                );
              }

              final popularMenus = allMenus
                  .where((m) => m.isPopular)
                  .toList()
                ..sort(MenuModel.compareFeatured);

              final recommendedMenus = allMenus
                  .where((m) => m.isRecommended)
                  .toList()
                ..sort(MenuModel.compareFeatured);

              return ListenableBuilder(
                listenable: widget.cartService,
                builder: (context, _) {
                  return RefreshIndicator(
                    onRefresh: _reloadMenus,
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                            child: _BerandaPromoBanner(
                              onTap: () => widget.onBrowseAllMenu?.call(),
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: _CategoryShortcutRow(
                            onSelectCategory: (category) {
                              widget.onSelectCategory?.call(category);
                            },
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: _SectionHeader(
                            title: 'Menu Populer',
                            subtitle: 'Favorit pelanggan Warung Sate Ayam Annie',
                            actionLabel: 'Lihat Semua',
                            onAction: () => widget.onBrowseAllMenu?.call(),
                          ),
                        ),
                        if (popularMenus.isEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                              child: _InlineEmptyCard(
                                message:
                                    'Belum ada menu yang ditandai Populer.',
                                actionLabel: 'Muat Ulang',
                                onAction: _reloadMenus,
                              ),
                            ),
                          )
                        else
                          SliverToBoxAdapter(
                            child: SizedBox(
                              height: 238,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                padding:
                                    const EdgeInsets.fromLTRB(16, 2, 16, 10),
                                itemCount: popularMenus.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 12),
                                itemBuilder: (context, index) {
                                  final menu = popularMenus[index];
                                  return _PopularMenuCard(
                                    menu: menu,
                                    quantityInCart:
                                        widget.cartService.quantityFor(menu.id),
                                    onAddToCart: () => _handleAddToCart(menu),
                                  );
                                },
                              ),
                            ),
                          ),
                        SliverToBoxAdapter(
                          child: _SectionHeader(
                            title: 'Rekomendasi Untukmu',
                            subtitle: 'Pilihan hangat terbaik hari ini',
                            actionLabel: 'Lihat Semua',
                            onAction: () => widget.onBrowseAllMenu?.call(),
                          ),
                        ),
                        if (recommendedMenus.isEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                              child: _InlineEmptyCard(
                                message:
                                    'Belum ada menu yang ditandai Rekomendasi.',
                                actionLabel: 'Lihat Semua Menu',
                                onAction: () => widget.onBrowseAllMenu?.call(),
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                            sliver: SliverList.separated(
                              itemCount: recommendedMenus.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final menu = recommendedMenus[index];
                                return MenuCard(
                                  menu: menu,
                                  quantityInCart:
                                      widget.cartService.quantityFor(menu.id),
                                  onAddToCart: () => _handleAddToCart(menu),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSearchResults(
    BuildContext context, {
    required String query,
    required List<MenuModel> results,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (results.isEmpty) {
      return _BerandaStateFeedback(
        icon: Icons.search_off_rounded,
        iconColor: colors.primary,
        title: 'Menu Tidak Ditemukan',
        message: 'Tidak ada menu yang cocok dengan kata kunci "$query".',
        actionLabel: 'Reset Pencarian',
        actionIcon: Icons.close_rounded,
        onAction: _clearSearch,
      );
    }

    return ListenableBuilder(
      listenable: widget.cartService,
      builder: (context, _) {
        return RefreshIndicator(
          onRefresh: _reloadMenus,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            itemCount: results.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              if (index == 0) {
                return Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Hasil pencarian "$query"',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      '${results.length} menu',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                );
              }
              final menu = results[index - 1];
              return MenuCard(
                menu: menu,
                quantityInCart: widget.cartService.quantityFor(menu.id),
                onAddToCart: () => _handleAddToCart(menu),
              );
            },
          ),
        );
      },
    );
  }
}

class _BerandaRedHeader extends StatelessWidget {
  const _BerandaRedHeader({
    required this.userName,
    required this.searchController,
    required this.searchQuery,
    required this.cartService,
    required this.onClearSearch,
    this.onCartTap,
  });

  final String userName;
  final TextEditingController searchController;
  final String searchQuery;
  final CartService cartService;
  final VoidCallback onClearSearch;
  final VoidCallback? onCartTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      padding: EdgeInsets.fromLTRB(16, topPadding + 14, 16, 18),
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(26),
        ),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.2),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Warung Sate Ayam Annie',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.92),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Halo, $userName!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              ListenableBuilder(
                listenable: cartService,
                builder: (context, _) {
                  final totalQty = cartService.totalQty;
                  return Material(
                    color: Colors.white.withValues(alpha: 0.18),
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: onCartTap,
                      customBorder: const CircleBorder(),
                      child: SizedBox(
                        width: 42,
                        height: 42,
                        child: Center(
                          child: Badge(
                            isLabelVisible: totalQty > 0,
                            backgroundColor: colors.secondary,
                            textColor: colors.onSurface,
                            label: Text(
                              totalQty > 99 ? '99+' : '$totalQty',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            child: const Icon(
                              Icons.shopping_bag_outlined,
                              color: Colors.white,
                              size: 21,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: searchController,
            textInputAction: TextInputAction.search,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 14,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              hintText: 'Cari Sate Ayam Annie, gule, minuman...',
              hintStyle: TextStyle(
                color: colors.onSurfaceVariant.withValues(alpha: 0.8),
                fontSize: 14,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: colors.onSurfaceVariant,
              ),
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      onPressed: onClearSearch,
                      tooltip: 'Hapus pencarian',
                      icon: Icon(
                        Icons.close_rounded,
                        color: colors.onSurfaceVariant,
                      ),
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide(color: colors.secondary, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BerandaPromoBanner extends StatelessWidget {
  const _BerandaPromoBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFCA28), Color(0xFFFFB300)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFB300).withValues(alpha: 0.28),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'WARUNG SATE AYAM ANNIE',
                  style: TextStyle(
                    color: colors.primary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Bumbu kacang khas, dibakar hangat setiap pesanan!',
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    height: 1.22,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 32,
                  child: ElevatedButton(
                    onPressed: onTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: const Text('Jelajahi Menu'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.local_fire_department_rounded,
              color: colors.primary,
              size: 36,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryShortcutRow extends StatelessWidget {
  const _CategoryShortcutRow({required this.onSelectCategory});

  final ValueChanged<String> onSelectCategory;

  static const _items = [
    (
      label: MenuModel.kategoriUtama,
      icon: Icons.local_fire_department_rounded,
      color: Color(0xFFC92A2A),
      bg: Color(0xFFFDECEC),
    ),
    (
      label: MenuModel.kategoriPendamping,
      icon: Icons.rice_bowl_rounded,
      color: Color(0xFFC47A00),
      bg: Color(0xFFFFF4D1),
    ),
    (
      label: MenuModel.kategoriMinuman,
      icon: Icons.local_drink_rounded,
      color: Color(0xFF0E7490),
      bg: Color(0xFFE6F5F9),
    ),
    (
      label: MenuModel.kategoriSemua,
      icon: Icons.grid_view_rounded,
      color: Color(0xFF1F1B18),
      bg: Color(0xFFEEE8E1),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: Row(
        children: [
          for (var i = 0; i < _items.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: () => onSelectCategory(_items[i].label),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 4,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.outline),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: _items[i].bg,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _items[i].icon,
                            size: 18,
                            color: _items[i].color,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _items[i].label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.onSurface,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              actionLabel,
              style: const TextStyle(fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _PopularMenuCard extends StatelessWidget {
  const _PopularMenuCard({
    required this.menu,
    required this.quantityInCart,
    required this.onAddToCart,
  });

  final MenuModel menu;
  final int quantityInCart;
  final VoidCallback onAddToCart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final available = menu.isTersedia;

    return Container(
      width: 174,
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
        opacity: available ? 1.0 : 0.7,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  MenuThumbnail(
                    menu: menu,
                    width: double.infinity,
                    height: 98,
                    borderRadius: 14,
                    iconSize: 38,
                  ),
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.secondary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Populer',
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  if (quantityInCart > 0)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${quantityInCart}x',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                menu.namaMenu,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colors.onSurface,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  const Icon(
                    Icons.star_rounded,
                    size: 14,
                    color: Color(0xFFF59F00),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    child: Text(
                      menu.rating > 0
                          ? (menu.reviewCount > 0
                              ? '${menu.ratingFormatted} (${menu.reviewCount})'
                              : menu.ratingFormatted)
                          : menu.kategori,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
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
                        fontSize: 14,
                      ),
                    ),
                  ),
                  available
                      ? Material(
                          color: colors.primary,
                          shape: const CircleBorder(),
                          child: InkWell(
                            onTap: onAddToCart,
                            customBorder: const CircleBorder(),
                            child: const SizedBox(
                              width: 32,
                              height: 32,
                              child: Icon(
                                Icons.add_rounded,
                                color: Colors.white,
                                size: 19,
                              ),
                            ),
                          ),
                        )
                      : Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEBE6E0),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Habis',
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineEmptyCard extends StatelessWidget {
  const _InlineEmptyCard({
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outline),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, color: colors.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 12.5,
              ),
            ),
          ),
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel, style: const TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

class _BerandaStateFeedback extends StatelessWidget {
  const _BerandaStateFeedback({
    this.icon,
    this.iconColor,
    this.customLeading,
    required this.title,
    required this.message,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  final IconData? icon;
  final Color? iconColor;
  final Widget? customLeading;
  final String title;
  final String message;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (customLeading != null)
                customLeading!
              else if (icon != null)
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: (iconColor ?? colors.primary).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(
                    icon,
                    size: 30,
                    color: iconColor ?? colors.primary,
                  ),
                ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: onAction,
                  icon: Icon(actionIcon ?? Icons.refresh_rounded, size: 18),
                  label: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
