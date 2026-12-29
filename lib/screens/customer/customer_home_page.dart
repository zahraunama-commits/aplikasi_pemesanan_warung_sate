import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/models/menu_model.dart';
import 'package:flutter_kelompok_keren/models/order_model.dart';
import 'package:flutter_kelompok_keren/models/user_model.dart';
import 'package:flutter_kelompok_keren/widgets/custom_animation.dart';
import 'package:flutter_kelompok_keren/screens/customer/cart_tab.dart';
import 'package:flutter_kelompok_keren/screens/customer/customer_beranda_tab.dart';
import 'package:flutter_kelompok_keren/screens/customer/menu_catalog_tab.dart';
import 'package:flutter_kelompok_keren/screens/customer/order_history_tab.dart';
import 'package:flutter_kelompok_keren/services/cart_service.dart';
import 'package:flutter_kelompok_keren/services/menu_service.dart';
import 'package:flutter_kelompok_keren/services/order_service.dart';

/// Shell utama POV Pelanggan (`role == 'customer'`) bergaya merah-putih-kuning
/// dengan Bottom Navigation Bar 5 tab: Beranda, Menu, Keranjang, Pesanan, dan Profil.
///
/// Halaman admin milik Zara tidak diubah.
class CustomerHomePage extends StatefulWidget {
  const CustomerHomePage({
    super.key,
    required this.user,
    required this.isSigningOut,
    required this.onSignOut,
    this.menuService,
    this.cartService,
    this.orderService,
  });

  final UserModel user;
  final bool isSigningOut;
  final VoidCallback onSignOut;
  final MenuService? menuService;
  final CartService? cartService;
  final OrderService? orderService;

  @override
  State<CustomerHomePage> createState() => _CustomerHomePageState();
}

class _CustomerHomePageState extends State<CustomerHomePage> {
  late final MenuService _menuService;
  late final CartService _cartService;
  late final OrderService _orderService;
  late final bool _ownsCartService;
  late Stream<List<OrderModel>> _ordersStream;
  final ValueNotifier<String> _selectedMenuCategory =
      ValueNotifier<String>(MenuModel.kategoriSemua);

  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _menuService = widget.menuService ?? MenuService();
    _orderService = widget.orderService ?? OrderService();
    if (widget.cartService != null) {
      _cartService = widget.cartService!;
      _ownsCartService = false;
    } else {
      _cartService = CartService();
      _ownsCartService = true;
    }
    _ordersStream = _orderService.watchUserOrders(widget.user.uid);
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

  void _retryOrdersStream() {
    setState(() {
      _ordersStream = _orderService.watchUserOrders(widget.user.uid);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return StreamBuilder<List<OrderModel>>(
      stream: _ordersStream,
      builder: (context, ordersSnapshot) {
        final isOrdersLoading =
            ordersSnapshot.connectionState == ConnectionState.waiting &&
                !ordersSnapshot.hasData;
        final ordersError = ordersSnapshot.hasError
            ? OrderService.mapErrorMessage(ordersSnapshot.error!)
            : null;
        final orders = ordersSnapshot.data ?? const <OrderModel>[];
        final activeOrdersCount =
            orders.where((order) => order.isActive).length;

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
              CustomerCartTab(
                user: widget.user,
                cartService: _cartService,
                orderService: _orderService,
                onBrowseMenu: () => setState(() => _selectedIndex = 1),
                onOrderCreated: () => setState(() => _selectedIndex = 3),
              ),
              CustomerOrderHistoryTab(
                orders: orders,
                isLoading: isOrdersLoading,
                errorMessage: ordersError,
                onRetry: _retryOrdersStream,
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
                    NavigationDestination(
                      icon: Badge(
                        isLabelVisible: activeOrdersCount > 0,
                        backgroundColor: colors.secondary,
                        textColor: colors.onSurface,
                        label: Text(
                          activeOrdersCount > 99
                              ? '99+'
                              : '$activeOrdersCount',
                        ),
                        child: const Icon(Icons.receipt_long_outlined),
                      ),
                      selectedIcon: Badge(
                        isLabelVisible: activeOrdersCount > 0,
                        backgroundColor: colors.secondary,
                        textColor: colors.onSurface,
                        label: Text(
                          activeOrdersCount > 99
                              ? '99+'
                              : '$activeOrdersCount',
                        ),
                        child: const Icon(Icons.receipt_long_rounded),
                      ),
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
      },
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
              gradient: SateKuColors.headerGradient,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: SateKuColors.darkBrown.withValues(alpha: 0.22),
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
                  iconColor: SateKuColors.peanutBrown,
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
