import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/models/menu_model.dart';
import 'package:flutter_kelompok_keren/models/user_model.dart';
import 'package:flutter_kelompok_keren/screens/customer/customer_beranda_tab.dart';
import 'package:flutter_kelompok_keren/screens/customer/menu_catalog_tab.dart';
import 'package:flutter_kelompok_keren/services/cart_service.dart';
import 'package:flutter_kelompok_keren/services/menu_service.dart';

/// Shell utama POV Pelanggan (`role == 'customer'`) bergaya merah-putih-kuning
/// dengan Bottom Navigation Bar 5 tab: Beranda, Menu, Keranjang, Pesanan, dan Profil.
///
/// Logika checkout milik Vera (`_CustomerCartPreviewTab`) dan halaman admin
/// milik Zara tidak diubah.
class CustomerHomePage extends StatefulWidget {
  const CustomerHomePage({
    super.key,
    required this.user,
    required this.isSigningOut,
    required this.onSignOut,
    this.menuService,
    this.cartService,
  });

  final UserModel user;
  final bool isSigningOut;
  final VoidCallback onSignOut;
  final MenuService? menuService;
  final CartService? cartService;

  @override
  State<CustomerHomePage> createState() => _CustomerHomePageState();
}

class _CustomerHomePageState extends State<CustomerHomePage> {
  late final MenuService _menuService;
  late final CartService _cartService;
  late final bool _ownsCartService;
  final ValueNotifier<String> _selectedMenuCategory =
      ValueNotifier<String>(MenuModel.kategoriSemua);

  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _menuService = widget.menuService ?? MenuService();
    if (widget.cartService != null) {
      _cartService = widget.cartService!;
      _ownsCartService = false;
    } else {
      _cartService = CartService();
      _ownsCartService = true;
    }
  }

  @override
  void dispose() {
    _selectedMenuCategory.dispose();
    if (_ownsCartService) {
      _cartService.dispose();
    }
    super.dispose();
  }

  void _openMenuWithCategory(String category) {
    _selectedMenuCategory.value = category;
    setState(() => _selectedIndex = 1);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          CustomerBerandaTab(
            menuService: _menuService,
            cartService: _cartService,
            userName: widget.user.nama,
            onCartTap: () => setState(() => _selectedIndex = 2),
            onBrowseAllMenu: () =>
                _openMenuWithCategory(MenuModel.kategoriSemua),
            onSelectCategory: _openMenuWithCategory,
          ),
          MenuCatalogTab(
            menuService: _menuService,
            cartService: _cartService,
            userName: widget.user.nama,
            selectedCategoryListenable: _selectedMenuCategory,
            onCartTap: () => setState(() => _selectedIndex = 2),
          ),
          _CustomerCartPreviewTab(
            cartService: _cartService,
            onBrowseMenu: () => setState(() => _selectedIndex = 1),
          ),
          _CustomerHistoryPlaceholderTab(
            onBrowseMenu: () => setState(() => _selectedIndex = 1),
          ),
          _CustomerProfileTab(
            user: widget.user,
            isSigningOut: widget.isSigningOut,
            onSignOut: widget.onSignOut,
            onOpenHistory: () => setState(() => _selectedIndex = 3),
            onOpenCart: () => setState(() => _selectedIndex = 2),
            onOpenMenu: () => setState(() => _selectedIndex = 1),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border(top: BorderSide(color: colors.outline)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: ListenableBuilder(
          listenable: _cartService,
          builder: (context, _) {
            final totalQty = _cartService.totalQty;
            return NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) {
                setState(() => _selectedIndex = index);
              },
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: 'Beranda',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.restaurant_menu_outlined),
                  selectedIcon: Icon(Icons.restaurant_menu_rounded),
                  label: 'Menu',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: totalQty > 0,
                    backgroundColor: colors.primary,
                    textColor: Colors.white,
                    label: Text(totalQty > 99 ? '99+' : '$totalQty'),
                    child: const Icon(Icons.shopping_bag_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: totalQty > 0,
                    backgroundColor: colors.primary,
                    textColor: Colors.white,
                    label: Text(totalQty > 99 ? '99+' : '$totalQty'),
                    child: const Icon(Icons.shopping_bag_rounded),
                  ),
                  label: 'Keranjang',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(Icons.receipt_long_rounded),
                  label: 'Pesanan',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: 'Profil',
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Tampilan Keranjang (referensi desain 1.4): menampilkan item yang sudah
/// ditambahkan dari tab Menu secara read-only + ringkasan total sementara.
/// Logika ubah qty, hapus, dan simpan ke Firestore akan aktif di Fitur 3.
class _CustomerCartPreviewTab extends StatelessWidget {
  const _CustomerCartPreviewTab({
    required this.cartService,
    required this.onBrowseMenu,
  });

  final CartService cartService;
  final VoidCallback onBrowseMenu;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SafeArea(
      child: ListenableBuilder(
        listenable: cartService,
        builder: (context, _) {
          final items = cartService.items;
          final totalQty = cartService.totalQty;
          final totalHarga = items.fold<double>(
            0,
            (sum, item) => sum + item.subtotal,
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Keranjang',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      items.isEmpty
                          ? 'Belum ada item dipilih'
                          : '$totalQty item dipilih',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(26),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 64,
                                    height: 64,
                                    decoration: BoxDecoration(
                                      color: colors.primaryContainer,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.shopping_bag_outlined,
                                      size: 32,
                                      color: colors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Keranjang Kosong',
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Pilih menu favoritmu dari tab Menu. '
                                    'Fitur ubah jumlah & checkout akan aktif '
                                    'pada tahap Fitur 3.',
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: colors.onSurfaceVariant,
                                      height: 1.45,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 48,
                                    child: ElevatedButton(
                                      onPressed: onBrowseMenu,
                                      child: const Text('Lihat Katalog Menu'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        children: [
                          for (final item in items) ...[
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: colors.outline),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      color: colors.primaryContainer,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      Icons.restaurant_menu_rounded,
                                      color: colors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.menu.namaMenu,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${item.qty} × ${item.menu.hargaFormatted}',
                                          style: TextStyle(
                                            color: colors.onSurfaceVariant,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    MenuModel.formatRupiah(item.subtotal),
                                    style: TextStyle(
                                      color: colors.primary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: colors.outline),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Ringkasan Sementara',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Text(
                                      'Total Porsi',
                                      style: TextStyle(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      '$totalQty porsi',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                const Divider(),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    const Text(
                                      'Total',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      MenuModel.formatRupiah(totalHarga),
                                      style: TextStyle(
                                        color: colors.primary,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colors.secondaryContainer,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  color: colors.onSecondaryContainer,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Ubah jumlah, hapus item, dan checkout ke '
                                    'Firestore akan diaktifkan di Fitur 3.',
                                    style: TextStyle(
                                      color: colors.onSecondaryContainer,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 50,
                            child: ElevatedButton(
                              onPressed: null,
                              child: const Text('Checkout (Fitur 3)'),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Placeholder rapi untuk tab Riwayat Pesanan (Fitur 4A).
class _CustomerHistoryPlaceholderTab extends StatelessWidget {
  const _CustomerHistoryPlaceholderTab({required this.onBrowseMenu});

  final VoidCallback onBrowseMenu;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pesanan Saya',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Pantau status pesananmu di sini',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(26),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: colors.secondaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.receipt_long_outlined,
                            size: 30,
                            color: Color(0xFFB87800),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Riwayat Pesanan',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Daftar riwayat dan status pesanan real-time dari '
                          'Firestore akan dihubungkan pada tahap Fitur 4A.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: OutlinedButton.icon(
                            onPressed: onBrowseMenu,
                            icon: const Icon(Icons.restaurant_menu_rounded,
                                size: 18),
                            label: const Text('Kembali ke Menu'),
                          ),
                        ),
                      ],
                    ),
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

/// Tab Profil Pelanggan (referensi desain 1.5: kartu merah, avatar kuning, menu list, logout).
class _CustomerProfileTab extends StatelessWidget {
  const _CustomerProfileTab({
    required this.user,
    required this.isSigningOut,
    required this.onSignOut,
    required this.onOpenHistory,
    required this.onOpenCart,
    required this.onOpenMenu,
  });

  final UserModel user;
  final bool isSigningOut;
  final VoidCallback onSignOut;
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenCart;
  final VoidCallback onOpenMenu;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final initial =
        user.nama.trim().isNotEmpty ? user.nama.trim()[0].toUpperCase() : 'P';

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          Text(
            'Profil',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: colors.primary.withValues(alpha: 0.24),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: colors.secondary,
                  child: Text(
                    initial,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Pelanggan Aktif',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Aktivitas',
            style: theme.textTheme.labelLarge?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.outline),
            ),
            child: Column(
              children: [
                _ProfileMenuTile(
                  icon: Icons.restaurant_menu_rounded,
                  iconColor: colors.primary,
                  label: 'Katalog Menu',
                  onTap: onOpenMenu,
                ),
                const Divider(indent: 54),
                _ProfileMenuTile(
                  icon: Icons.shopping_bag_outlined,
                  iconColor: const Color(0xFFB87800),
                  label: 'Keranjang Belanja',
                  onTap: onOpenCart,
                ),
                const Divider(indent: 54),
                _ProfileMenuTile(
                  icon: Icons.receipt_long_outlined,
                  iconColor: colors.primary,
                  label: 'Riwayat Pesanan',
                  onTap: onOpenHistory,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Informasi Warung',
            style: theme.textTheme.labelLarge?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.outline),
            ),
            child: Column(
              children: [
                _ProfileMenuTile(
                  icon: Icons.storefront_outlined,
                  iconColor: colors.onSurfaceVariant,
                  label: 'Warung Sate Ayam Annie',
                  trailingText: 'Buka',
                  onTap: null,
                ),
                const Divider(indent: 54),
                _ProfileMenuTile(
                  icon: Icons.verified_user_outlined,
                  iconColor: colors.onSurfaceVariant,
                  label: 'Peran Akun',
                  trailingText: user.role.toUpperCase(),
                  onTap: null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 50,
            child: OutlinedButton.icon(
              onPressed: isSigningOut ? null : onSignOut,
              icon: isSigningOut
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: colors.primary,
                      ),
                    )
                  : const Icon(Icons.logout_rounded, size: 19),
              label: Text(isSigningOut ? 'Keluar...' : 'Keluar'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
    this.trailingText,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String? trailingText;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      leading: Icon(icon, color: iconColor, size: 22),
      title: Text(
        label,
        style: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: trailingText != null
          ? Text(
              trailingText!,
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            )
          : Icon(
              Icons.chevron_right_rounded,
              color: colors.onSurfaceVariant,
            ),
    );
  }
}
