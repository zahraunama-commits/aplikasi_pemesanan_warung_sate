import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/models/menu_model.dart';
import 'package:flutter_kelompok_keren/services/cart_service.dart';
import 'package:flutter_kelompok_keren/services/menu_service.dart';
import 'package:flutter_kelompok_keren/widgets/menu_card.dart';

/// Tab Katalog & Pencarian Menu untuk POV Pelanggan.
///
/// Tampilan mengikuti tema merah-putih-kuning/emas dengan header merah
/// melengkung, kolom pencarian pill putih, banner promo kuning/emas,
/// filter kategori, daftar kartu menu real-time dari Firestore, serta
/// state kosong/error lengkap dengan tombol **Muat Ulang**.
class MenuCatalogTab extends StatefulWidget {
  const MenuCatalogTab({
    super.key,
    required this.menuService,
    required this.cartService,
    this.userName = 'Pelanggan',
    this.onCartTap,
    this.selectedCategoryListenable,
  });

  final MenuService menuService;
  final CartService cartService;
  final String userName;
  final VoidCallback? onCartTap;

  /// Opsional: memungkinkan halaman Beranda memilih kategori secara langsung
  /// saat pelanggan menekan pintasan kategori.
  final ValueNotifier<String>? selectedCategoryListenable;

  @override
  State<MenuCatalogTab> createState() => _MenuCatalogTabState();
}

class _MenuCatalogTabState extends State<MenuCatalogTab> {
  final TextEditingController _searchController = TextEditingController();

  late Stream<List<MenuModel>> _menuStream;
  String _selectedCategory = MenuModel.kategoriSemua;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _menuStream = widget.menuService.watchMenus();
    _searchController.addListener(_handleSearchChanged);

    final externalCategory = widget.selectedCategoryListenable;
    if (externalCategory != null) {
      _selectedCategory = externalCategory.value;
      externalCategory.addListener(_handleExternalCategoryChanged);
    }
  }

  @override
  void didUpdateWidget(covariant MenuCatalogTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedCategoryListenable !=
        widget.selectedCategoryListenable) {
      oldWidget.selectedCategoryListenable
          ?.removeListener(_handleExternalCategoryChanged);
      final next = widget.selectedCategoryListenable;
      if (next != null) {
        _selectedCategory = next.value;
        next.addListener(_handleExternalCategoryChanged);
      }
    }
  }

  @override
  void dispose() {
    widget.selectedCategoryListenable
        ?.removeListener(_handleExternalCategoryChanged);
    _searchController.removeListener(_handleSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _handleExternalCategoryChanged() {
    final next = widget.selectedCategoryListenable?.value;
    if (next == null || next == _selectedCategory) return;
    setState(() => _selectedCategory = next);
  }

  void _selectCategory(String category) {
    setState(() => _selectedCategory = category);
    final external = widget.selectedCategoryListenable;
    if (external != null && external.value != category) {
      external.value = category;
    }
  }

  void _handleSearchChanged() {
    final nextQuery = _searchController.text;
    if (nextQuery == _searchQuery) return;
    setState(() => _searchQuery = nextQuery);
  }

  void _clearSearch() {
    _searchController.clear();
  }

  void _resetFilters() {
    _selectCategory(MenuModel.kategoriSemua);
    setState(() => _searchQuery = '');
    _searchController.clear();
  }

  Future<void> _retryStream() async {
    setState(() {
      _menuStream = widget.menuService.watchMenus();
    });
  }

  List<String> _buildCategoryList(List<MenuModel> allMenus) {
    final categories = <String>[...MenuModel.filterCategories];
    for (final menu in allMenus) {
      if (!categories.contains(menu.kategori)) {
        categories.add(menu.kategori);
      }
    }
    return categories;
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
        _CustomerRedHeader(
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
                return const _StateFeedback(
                  icon: null,
                  title: 'Memuat daftar menu...',
                  message: 'Menghubungkan ke katalog Warung Sate Ayam Annie.',
                  customLeading: CircularProgressIndicator(),
                );
              }

              if (snapshot.hasError) {
                return _StateFeedback(
                  icon: Icons.wifi_off_rounded,
                  iconColor: colors.error,
                  title: 'Gagal Memuat Menu',
                  message: MenuService.mapErrorMessage(snapshot.error!),
                  actionLabel: 'Muat Ulang',
                  actionIcon: Icons.refresh_rounded,
                  onAction: _retryStream,
                );
              }

              final allMenus = snapshot.data ?? const <MenuModel>[];
              if (allMenus.isEmpty) {
                return _StateFeedback(
                  icon: Icons.restaurant_menu_rounded,
                  iconColor: colors.primary,
                  title: 'Belum Ada Menu',
                  message:
                      'Belum ada menu tersedia saat ini. Pastikan 8 menu awal '
                      'Warung Sate Ayam Annie sudah ditambahkan pada koleksi '
                      'menus di Firestore.',
                  actionLabel: 'Muat Ulang',
                  actionIcon: Icons.refresh_rounded,
                  onAction: _retryStream,
                );
              }

              final categories = _buildCategoryList(allMenus);
              final activeCategory = categories.contains(_selectedCategory)
                  ? _selectedCategory
                  : MenuModel.kategoriSemua;

              final filteredMenus = allMenus
                  .where(
                    (menu) => menu.matchesFilter(
                      selectedCategory: activeCategory,
                      query: _searchQuery,
                    ),
                  )
                  .toList();

              return ListenableBuilder(
                listenable: widget.cartService,
                builder: (context, _) {
                  final availableCount =
                      filteredMenus.where((m) => m.isTersedia).length;

                  return RefreshIndicator(
                    onRefresh: _retryStream,
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                            child: _PromoBanner(
                              onTap: () =>
                                  _selectCategory(MenuModel.kategoriUtama),
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                            child: Row(
                              children: [
                                for (var i = 0; i < categories.length; i++) ...[
                                  if (i > 0) const SizedBox(width: 8),
                                  _CategoryChip(
                                    label: categories[i],
                                    selected: activeCategory == categories[i],
                                    onSelected: () =>
                                        _selectCategory(categories[i]),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                            child: Row(
                              children: [
                                Text(
                                  activeCategory == MenuModel.kategoriSemua
                                      ? 'Semua Menu'
                                      : 'Kategori $activeCategory',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: colors.onSurface,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '$availableCount/${filteredMenus.length} tersedia',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (filteredMenus.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: _StateFeedback(
                              icon: Icons.search_off_rounded,
                              iconColor: colors.primary,
                              title: 'Menu Tidak Ditemukan',
                              message:
                                  'Tidak ada menu yang cocok dengan pencarian atau '
                                  'kategori "$activeCategory".',
                              actionLabel: 'Reset Filter',
                              actionIcon: Icons.filter_alt_off_rounded,
                              onAction: _resetFilters,
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                            sliver: SliverList.separated(
                              itemCount: filteredMenus.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final menu = filteredMenus[index];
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
}

class _CustomerRedHeader extends StatelessWidget {
  const _CustomerRedHeader({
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
                          Icons.restaurant_menu_rounded,
                          size: 14,
                          color: Colors.white.withValues(alpha: 0.88),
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
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Daftar Menu',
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
              hintText: 'Cari sate, gule, lontong, minuman...',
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

class _PromoBanner extends StatelessWidget {
  const _PromoBanner({required this.onTap});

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
                  'MENU ANDALAN',
                  style: TextStyle(
                    color: colors.primary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Sate hangat siap dipesan langsung!',
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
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
                    child: const Text('Lihat Menu Utama'),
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
              color: Colors.white.withValues(alpha: 0.88),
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

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      showCheckmark: false,
      labelStyle: TextStyle(
        color: selected ? Colors.white : colors.onSurfaceVariant,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
        fontSize: 13,
      ),
      backgroundColor: Colors.white,
      selectedColor: colors.primary,
      side: BorderSide(
        color: selected ? colors.primary : colors.outline,
      ),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    );
  }
}

class _StateFeedback extends StatelessWidget {
  const _StateFeedback({
    required this.icon,
    required this.title,
    required this.message,
    this.iconColor,
    this.customLeading,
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
