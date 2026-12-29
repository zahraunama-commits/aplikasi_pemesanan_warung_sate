import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/models/menu_model.dart';
import 'package:flutter_kelompok_keren/models/order_model.dart';
import 'package:flutter_kelompok_keren/models/user_model.dart';
import 'package:flutter_kelompok_keren/services/menu_service.dart';
import 'package:flutter_kelompok_keren/services/order_service.dart';
import 'package:flutter_kelompok_keren/widgets/custom_animation.dart';
import 'package:flutter_kelompok_keren/widgets/menu_card.dart';
import 'package:flutter_kelompok_keren/widgets/order_status_badge.dart';

/// Panel Admin Warung Sate Ayam Annie (referensi desain 2.2–2.5).
///
/// Hanya merombak tampilan UI dengan warna merah-putih-kuning dan membaca
/// katalog menu melalui `MenuService` yang sudah ada. Fitur CRUD menu,
/// antrean pesanan, dan statistik transaksi akan diaktifkan pada Fitur 4B.
class AdminHomePage extends StatefulWidget {
  const AdminHomePage({
    super.key,
    required this.user,
    required this.isSigningOut,
    required this.onSignOut,
    this.menuService,
    this.ordersStream,
  });

  final UserModel user;
  final bool isSigningOut;
  final VoidCallback onSignOut;
  final MenuService? menuService;
  final Stream<QuerySnapshot<Map<String, dynamic>>>? ordersStream;

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  late final MenuService _menuService;
  late Stream<List<MenuModel>> _menuStream;
  late Stream<QuerySnapshot<Map<String, dynamic>>> _ordersStream;

  int _selectedIndex = 0;
  String _selectedMenuFilter = 'Semua';
  String _selectedOrderFilter = 'Semua';

  static const List<String> _menuFilters = [
    'Semua',
    'Tersedia',
    'Habis',
  ];

  static const List<String> _orderFilters = [
    'Semua',
    'Menunggu',
    'Diproses',
    'Selesai',
  ];

  @override
  void initState() {
    super.initState();
    _menuService = widget.menuService ?? MenuService();
    _menuStream = _menuService.watchMenus();
    _ordersStream = widget.ordersStream ?? _createOrdersStream();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> _createOrdersStream() {
    return FirebaseFirestore.instance
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  void _retryOrdersStream() {
    setState(() {
      _ordersStream = widget.ordersStream ?? _createOrdersStream();
    });
  }

  void _openMenusWithFilter(String filter) {
    setState(() {
      _selectedMenuFilter = filter;
      _selectedIndex = 1;
    });
  }

  void _openOrdersWithFilter(String filter) {
    setState(() {
      _selectedOrderFilter = filter;
      _selectedIndex = 2;
    });
  }

  String get _pageTitle {
    switch (_selectedIndex) {
      case 0:
        return 'Dasbor';
      case 1:
        return 'Kelola Menu';
      case 2:
        return 'Kelola Pesanan';
      case 3:
      default:
        return 'Profil Admin';
    }
  }

  Future<void> _openMenuForm({MenuModel? menu}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _MenuFormSheet(
        menuService: _menuService,
        existingMenu: menu,
      ),
    );
    if (saved == true && mounted) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF1A7F44),
          content: Text(
            menu == null
                ? 'Menu baru berhasil ditambahkan.'
                : 'Perubahan menu berhasil disimpan.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final initial = widget.user.nama.trim().isNotEmpty
        ? widget.user.nama.trim()[0].toUpperCase()
        : 'A';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      floatingActionButton: _selectedIndex == 1
          ? FloatingActionButton.extended(
              onPressed: () => _openMenuForm(),
              backgroundColor: colors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Tambah Menu',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
      body: Column(
        children: [
          _AdminRedHeader(
            title: _pageTitle,
            initial: initial,
            isSigningOut: widget.isSigningOut,
            onSignOut: widget.onSignOut,
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _ordersStream,
              builder: (context, ordersSnapshot) {
                final isOrdersLoading =
                    ordersSnapshot.connectionState == ConnectionState.waiting &&
                        !ordersSnapshot.hasData;
                final ordersError = ordersSnapshot.hasError
                    ? OrderService.mapErrorMessage(ordersSnapshot.error!)
                    : null;
                final docs = ordersSnapshot.data?.docs ?? const [];
                final allOrders = <OrderModel>[];
                for (final doc in docs) {
                  final parsed = OrderModel.tryFromFirestore(doc);
                  if (parsed != null) {
                    allOrders.add(parsed);
                  }
                }
                final pendingCount =
                    allOrders.where((o) => o.isMenunggu).length;
                final processingCount =
                    allOrders.where((o) => o.isDiproses).length;

                return IndexedStack(
                  index: _selectedIndex,
                  children: [
                    _AdminDashboardTab(
                      menuStream: _menuStream,
                      orders: allOrders,
                      hasOrdersData: ordersSnapshot.hasData,
                      isOrdersLoading: isOrdersLoading,
                      ordersError: ordersError,
                      onRetryOrders: _retryOrdersStream,
                      onRetryMenus: () => setState(
                        () => _menuStream = _menuService.watchMenus(),
                      ),
                      pendingOrdersCount: pendingCount,
                      processingOrdersCount: processingCount,
                      onTapTotalMenu: () => _openMenusWithFilter('Semua'),
                      onTapAvailableMenu: () =>
                          _openMenusWithFilter('Tersedia'),
                      onTapPendingOrders: () =>
                          _openOrdersWithFilter('Menunggu'),
                      onTapProcessingOrders: () =>
                          _openOrdersWithFilter('Diproses'),
                      onSeeMenus: () => _openMenusWithFilter('Semua'),
                      onSeeOrders: () => _openOrdersWithFilter('Semua'),
                    ),
                    _AdminMenuListTab(
                      menuStream: _menuStream,
                      menuService: _menuService,
                      filters: _menuFilters,
                      selectedFilter: _selectedMenuFilter,
                      onFilterChanged: (filter) {
                        setState(() => _selectedMenuFilter = filter);
                      },
                      onAddMenu: () => _openMenuForm(),
                      onEditMenu: (menu) => _openMenuForm(menu: menu),
                      onRetry: () => setState(
                        () => _menuStream = _menuService.watchMenus(),
                      ),
                    ),
                    _AdminOrdersTab(
                      filters: _orderFilters,
                      selectedFilter: _selectedOrderFilter,
                      orders: allOrders,
                      isLoading: isOrdersLoading,
                      errorMessage: ordersError,
                      onRetry: _retryOrdersStream,
                      onFilterChanged: (filter) {
                        setState(() => _selectedOrderFilter = filter);
                      },
                    ),
                    _AdminProfileTab(
                      user: widget.user,
                      isSigningOut: widget.isSigningOut,
                      onSignOut: widget.onSignOut,
                    ),
                  ],
                );
              },
            ),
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
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            setState(() => _selectedIndex = index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: 'Dasbor',
            ),
            NavigationDestination(
              icon: Icon(Icons.restaurant_menu_outlined),
              selectedIcon: Icon(Icons.restaurant_menu_rounded),
              label: 'Menu',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long_rounded),
              label: 'Pesanan',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminRedHeader extends StatelessWidget {
  const _AdminRedHeader({
    required this.title,
    required this.initial,
    required this.isSigningOut,
    required this.onSignOut,
  });

  final String title;
  final String initial;
  final bool isSigningOut;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      padding: EdgeInsets.fromLTRB(18, topPadding + 14, 16, 16),
      decoration: BoxDecoration(
        gradient: SateKuColors.adminHeaderGradient,
        boxShadow: [
          BoxShadow(
            color: SateKuColors.darkBrown.withValues(alpha: 0.24),
            blurRadius: 14,
            offset: const Offset(0, 4),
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
                  'ADMIN PANEL',
                  style: TextStyle(
                    color: SateKuColors.cream.withValues(alpha: 0.92),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: isSigningOut ? null : onSignOut,
            tooltip: 'Keluar',
            icon: isSigningOut
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.logout_rounded, color: Colors.white),
          ),
          const SizedBox(width: 4),
          CircleAvatar(
            radius: 18,
            backgroundColor: SateKuColors.goldenYellow,
            child: Text(
              initial,
              style: const TextStyle(
                color: SateKuColors.darkBrown,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminDashboardTab extends StatelessWidget {
  const _AdminDashboardTab({
    required this.menuStream,
    required this.orders,
    required this.hasOrdersData,
    required this.isOrdersLoading,
    required this.ordersError,
    required this.onRetryOrders,
    required this.onRetryMenus,
    required this.pendingOrdersCount,
    required this.processingOrdersCount,
    required this.onTapTotalMenu,
    required this.onTapAvailableMenu,
    required this.onTapPendingOrders,
    required this.onTapProcessingOrders,
    required this.onSeeMenus,
    required this.onSeeOrders,
  });

  final Stream<List<MenuModel>> menuStream;
  final List<OrderModel> orders;
  final bool hasOrdersData;
  final bool isOrdersLoading;
  final String? ordersError;
  final VoidCallback onRetryOrders;
  final VoidCallback onRetryMenus;
  final int pendingOrdersCount;
  final int processingOrdersCount;
  final VoidCallback onTapTotalMenu;
  final VoidCallback onTapAvailableMenu;
  final VoidCallback onTapPendingOrders;
  final VoidCallback onTapProcessingOrders;
  final VoidCallback onSeeMenus;
  final VoidCallback onSeeOrders;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return StreamBuilder<List<MenuModel>>(
      stream: menuStream,
      builder: (context, menuSnapshot) {
        final isMenusLoading =
            menuSnapshot.connectionState == ConnectionState.waiting &&
                !menuSnapshot.hasData;
        final hasMenuError = menuSnapshot.hasError;
        final menus = menuSnapshot.data ?? const <MenuModel>[];
        final totalMenus = menus.length;
        final availableMenus = menus.where((m) => m.isTersedia).length;

        final hasAnyError = hasMenuError || ordersError != null;
        final errorMessage = hasMenuError
            ? MenuService.mapErrorMessage(menuSnapshot.error!)
            : ordersError;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            if (hasAnyError) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: SateKuColors.errorTint,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: SateKuColors.errorRust.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.wifi_off_rounded,
                      color: SateKuColors.errorRust,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Data belum dapat diperbarui',
                            style: TextStyle(
                              color: SateKuColors.darkBrown,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (errorMessage != null)
                            Text(
                              errorMessage,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: SateKuColors.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    TextButton(
                      onPressed: () {
                        if (hasMenuError) onRetryMenus();
                        if (ordersError != null) onRetryOrders();
                      },
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.restaurant_menu_rounded,
                    iconBg: colors.primaryContainer,
                    iconColor: colors.primary,
                    badgeText: hasMenuError ? 'error' : 'live',
                    isLoading: isMenusLoading,
                    value: menuSnapshot.hasData
                        ? '$totalMenus'
                        : (hasMenuError ? '!' : '0'),
                    label: 'Total Menu',
                    onTap: onTapTotalMenu,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.check_circle_outline_rounded,
                    iconBg: const Color(0xFFE6F6EC),
                    iconColor: const Color(0xFF1A7F44),
                    badgeText: hasMenuError ? 'error' : 'tersedia',
                    isLoading: isMenusLoading,
                    value: menuSnapshot.hasData
                        ? '$availableMenus'
                        : (hasMenuError ? '!' : '0'),
                    label: 'Menu Tersedia',
                    onTap: onTapAvailableMenu,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.hourglass_empty_rounded,
                    iconBg: const Color(0xFFFFF0C7),
                    iconColor: SateKuColors.peanutBrown,
                    badgeText: ordersError != null ? 'error' : 'live',
                    isLoading: isOrdersLoading,
                    value: hasOrdersData
                        ? '$pendingOrdersCount'
                        : (ordersError != null ? '!' : '0'),
                    label: 'Menunggu',
                    onTap: onTapPendingOrders,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.local_fire_department_rounded,
                    iconBg: SateKuColors.warmTint,
                    iconColor: SateKuColors.satayOrange,
                    badgeText: ordersError != null ? 'error' : 'live',
                    isLoading: isOrdersLoading,
                    value: hasOrdersData
                        ? '$processingOrdersCount'
                        : (ordersError != null ? '!' : '0'),
                    label: 'Diproses',
                    onTap: onTapProcessingOrders,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _WeeklySalesCard(
              orders: orders,
              isLoading: isOrdersLoading,
              errorMessage: ordersError,
              onRetry: onRetryOrders,
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Text(
                  'Aksi Cepat',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: onSeeOrders,
                  child: const Text('Lihat Pesanan'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _QuickActionCard(
              icon: Icons.restaurant_menu_rounded,
              title: 'Lihat Daftar Menu',
              subtitle: 'Pantau status tersedia/habis secara real-time',
              onTap: onSeeMenus,
            ),
            const SizedBox(height: 10),
            _QuickActionCard(
              icon: Icons.receipt_long_rounded,
              title: 'Antrean Pesanan',
              subtitle: 'Pantau dan kelola status pesanan secara real-time',
              onTap: onSeeOrders,
            ),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatefulWidget {
  const _StatCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.badgeText,
    required this.value,
    required this.label,
    this.isLoading = false,
    this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String badgeText;
  final String value;
  final String label;
  final bool isLoading;
  final VoidCallback? onTap;

  @override
  State<_StatCard> createState() => _StatCardState();
}

class _StatCardState extends State<_StatCard> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isLive = widget.badgeText == 'live';
    final isError = widget.badgeText == 'error';

    final badgeBg = isError
        ? SateKuColors.errorTint
        : (isLive ? const Color(0xFFE6F6EC) : SateKuColors.cream);
    final badgeFg = isError
        ? SateKuColors.errorRust
        : (isLive ? const Color(0xFF1A7F44) : SateKuColors.textSecondary);

    final borderColor = _isHovered
        ? widget.iconColor.withValues(alpha: 0.55)
        : SateKuColors.softOrangeBorder;

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() {
        _isHovered = false;
        _isPressed = false;
      }),
      child: AnimatedScale(
        scale: _isPressed ? 0.96 : (_isHovered ? 1.015 : 1.0),
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: SateKuColors.darkBrown
                    .withValues(alpha: _isHovered ? 0.12 : 0.06),
                blurRadius: _isHovered ? 18 : 14,
                offset: Offset(0, _isHovered ? 7 : 5),
              ),
            ],
          ),
          child: Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: borderColor, width: _isHovered ? 1.4 : 1),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap,
              onHighlightChanged: (pressed) {
                if (_isPressed != pressed) {
                  setState(() => _isPressed = pressed);
                }
              },
              borderRadius: BorderRadius.circular(20),
              splashColor: widget.iconColor.withValues(alpha: 0.14),
              highlightColor: widget.iconColor.withValues(alpha: 0.07),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: widget.iconBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            widget.icon,
                            color: widget.iconColor,
                            size: 18,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isLive) ...[
                                Container(
                                  width: 5,
                                  height: 5,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF1A7F44),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                widget.badgeText,
                                style: TextStyle(
                                  color: badgeFg,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 28,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: widget.isLoading
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: widget.iconColor,
                                ),
                              )
                            : AnimatedSwitcher(
                                duration: const Duration(milliseconds: 280),
                                transitionBuilder: (child, animation) {
                                  final slide = Tween<Offset>(
                                    begin: const Offset(0, 0.3),
                                    end: Offset.zero,
                                  ).animate(animation);
                                  return FadeTransition(
                                    opacity: animation,
                                    child: SlideTransition(
                                      position: slide,
                                      child: child,
                                    ),
                                  );
                                },
                                child: Text(
                                  widget.value,
                                  key: ValueKey(widget.value),
                                  style: TextStyle(
                                    color: isError
                                        ? SateKuColors.errorRust
                                        : SateKuColors.darkBrown,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (widget.onTap != null)
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color:
                                colors.onSurfaceVariant.withValues(alpha: 0.7),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DailySalesPoint {
  const _DailySalesPoint({
    required this.date,
    required this.dayLabel,
    required this.dateLabel,
    required this.totalSales,
    required this.orderCount,
  });

  final DateTime date;
  final String dayLabel;
  final String dateLabel;
  final double totalSales;
  final int orderCount;
}

/// Kartu grafik **Penjualan Mingguan** real-time 7 hari terakhir dari koleksi
/// Firestore `orders` (menghitung pesanan berstatus `Selesai`).
class _WeeklySalesCard extends StatefulWidget {
  const _WeeklySalesCard({
    required this.orders,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
  });

  final List<OrderModel> orders;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;

  @override
  State<_WeeklySalesCard> createState() => _WeeklySalesCardState();
}

class _WeeklySalesCardState extends State<_WeeklySalesCard> {
  static const List<String> _weekdayShort = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];
  static const List<String> _monthShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  int? _selectedIndex;

  List<_DailySalesPoint> _buildWeeklyPoints() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = today.subtract(const Duration(days: 6));

    final totals = List<double>.filled(7, 0);
    final counts = List<int>.filled(7, 0);

    for (final order in widget.orders) {
      if (!order.isSelesai) continue;
      final created = order.createdAt;
      if (created == null) continue;
      final local = created.toLocal();
      final day = DateTime(local.year, local.month, local.day);
      final diff = day.difference(start).inDays;
      if (diff >= 0 && diff < 7) {
        totals[diff] += order.totalHarga;
        counts[diff] += 1;
      }
    }

    return List.generate(7, (i) {
      final date = start.add(Duration(days: i));
      return _DailySalesPoint(
        date: date,
        dayLabel: _weekdayShort[date.weekday - 1],
        dateLabel: '${date.day} ${_monthShort[date.month - 1]}',
        totalSales: totals[i],
        orderCount: counts[i],
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final points = _buildWeeklyPoints();
    final totalWeekSales =
        points.fold<double>(0, (acc, p) => acc + p.totalSales);
    final totalWeekOrders = points.fold<int>(0, (acc, p) => acc + p.orderCount);
    final maxSale = points.fold<double>(
      0,
      (maxVal, p) => p.totalSales > maxVal ? p.totalSales : maxVal,
    );

    var peakIndex = 0;
    for (var i = 1; i < points.length; i++) {
      if (points[i].totalSales > points[peakIndex].totalSales) {
        peakIndex = i;
      }
    }

    final activePoint =
        (_selectedIndex != null && _selectedIndex! >= 0 && _selectedIndex! < 7)
            ? points[_selectedIndex!]
            : null;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: SateKuColors.softOrangeBorder),
        boxShadow: [
          BoxShadow(
            color: SateKuColors.darkBrown.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Penjualan Mingguan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: SateKuColors.darkBrown,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      child: Text(
                        widget.isLoading
                            ? 'Memuat data penjualan...'
                            : '${MenuModel.formatRupiah(totalWeekSales)} • '
                                '$totalWeekOrders pesanan selesai',
                        key: ValueKey('$totalWeekSales-$totalWeekOrders'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: SateKuColors.peanutBrown,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: widget.errorMessage != null
                      ? SateKuColors.errorTint
                      : const Color(0xFFE6F6EC),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: widget.errorMessage != null
                            ? SateKuColors.errorRust
                            : const Color(0xFF1A7F44),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      widget.errorMessage != null ? 'offline' : 'live',
                      style: TextStyle(
                        color: widget.errorMessage != null
                            ? SateKuColors.errorRust
                            : const Color(0xFF1A7F44),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (activePoint != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: SateKuColors.cream,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: SateKuColors.goldenYellow.withValues(alpha: 0.7),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.bar_chart_rounded,
                    size: 16,
                    color: SateKuColors.peanutBrown,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${activePoint.dayLabel}, ${activePoint.dateLabel} • '
                      '${activePoint.orderCount} pesanan',
                      style: const TextStyle(
                        color: SateKuColors.darkBrown,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    MenuModel.formatRupiah(activePoint.totalSales),
                    style: const TextStyle(
                      color: SateKuColors.satayOrange,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (widget.isLoading)
            const SizedBox(
              height: 120,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (widget.errorMessage != null)
            SizedBox(
              height: 120,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Grafik penjualan belum dapat dimuat.',
                      style: TextStyle(
                        color: SateKuColors.textSecondary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: widget.onRetry,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          else if (maxSale <= 0)
            SizedBox(
              height: 120,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.bar_chart_rounded,
                            size: 32,
                            color: SateKuColors.softOrangeBorder,
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Belum ada data penjualan',
                            style: TextStyle(
                              color: SateKuColors.textSecondary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      for (final point in points)
                        Column(
                          children: [
                            Container(
                              width: 24,
                              height: 6,
                              decoration: BoxDecoration(
                                color: SateKuColors.cream,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              point.dayLabel,
                              style: TextStyle(
                                color: colors.onSurfaceVariant,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            )
          else
            SizedBox(
              height: 128,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  for (var i = 0; i < points.length; i++)
                    Expanded(
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            setState(() {
                              _selectedIndex = _selectedIndex == i ? null : i;
                            });
                          },
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 420),
                                curve: Curves.easeOutCubic,
                                width: _selectedIndex == i ? 28 : 24,
                                height: points[i].totalSales <= 0
                                    ? 6
                                    : (88 * (points[i].totalSales / maxSale))
                                        .clamp(12.0, 88.0),
                                decoration: BoxDecoration(
                                  gradient: points[i].totalSales <= 0
                                      ? null
                                      : (_selectedIndex == i || i == peakIndex
                                          ? const LinearGradient(
                                              colors: [
                                                SateKuColors.goldenYellow,
                                                SateKuColors.satayOrange,
                                              ],
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                            )
                                          : LinearGradient(
                                              colors: i.isEven
                                                  ? const [
                                                      SateKuColors.satayOrange,
                                                      SateKuColors.peanutBrown,
                                                    ]
                                                  : const [
                                                      SateKuColors.peanutBrown,
                                                      SateKuColors.darkBrown,
                                                    ],
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                            )),
                                  color: points[i].totalSales <= 0
                                      ? SateKuColors.cream
                                      : null,
                                  borderRadius: BorderRadius.circular(8),
                                  border: _selectedIndex == i
                                      ? Border.all(
                                          color: SateKuColors.darkBrown,
                                          width: 1.5,
                                        )
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                points[i].dayLabel,
                                style: TextStyle(
                                  color: _selectedIndex == i
                                      ? SateKuColors.darkBrown
                                      : colors.onSurfaceVariant,
                                  fontSize: 11,
                                  fontWeight: _selectedIndex == i
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.outline),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: colors.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminMenuListTab extends StatefulWidget {
  const _AdminMenuListTab({
    required this.menuStream,
    required this.menuService,
    required this.filters,
    required this.selectedFilter,
    required this.onFilterChanged,
    required this.onAddMenu,
    required this.onEditMenu,
    required this.onRetry,
  });

  final Stream<List<MenuModel>> menuStream;
  final MenuService menuService;
  final List<String> filters;
  final String selectedFilter;
  final ValueChanged<String> onFilterChanged;
  final VoidCallback onAddMenu;
  final ValueChanged<MenuModel> onEditMenu;
  final VoidCallback onRetry;

  @override
  State<_AdminMenuListTab> createState() => _AdminMenuListTabState();
}

class _AdminMenuListTabState extends State<_AdminMenuListTab> {
  final Set<String> _busyMenuIds = <String>{};

  Future<void> _toggleAvailability(MenuModel menu, bool nextValue) async {
    if (_busyMenuIds.contains(menu.id)) return;
    setState(() => _busyMenuIds.add(menu.id));
    final messenger = ScaffoldMessenger.of(context);

    try {
      await widget.menuService.toggleMenuAvailability(
        menu: menu,
        isAvailable: nextValue,
      );
      if (!mounted) return;
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor:
              nextValue ? const Color(0xFF1A7F44) : const Color(0xFF5C4100),
          content: Text(
            '${menu.namaMenu} ditandai ${nextValue ? 'Tersedia' : 'Habis'}.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Theme.of(context).colorScheme.error,
          content: Text(MenuService.mapErrorMessage(e)),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _busyMenuIds.remove(menu.id));
      }
    }
  }

  Future<void> _confirmAndDelete(MenuModel menu) async {
    if (_busyMenuIds.contains(menu.id)) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Hapus Menu',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Yakin ingin menghapus menu ini?\n\n"${menu.namaMenu}" akan dihapus '
          'permanen dari daftar menu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyMenuIds.add(menu.id));
    final messenger = ScaffoldMessenger.of(context);

    try {
      await widget.menuService.deleteMenu(menu.id);
      if (!mounted) return;
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF1A7F44),
          content: Text('Menu "${menu.namaMenu}" berhasil dihapus.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Theme.of(context).colorScheme.error,
          content: Text(MenuService.mapErrorMessage(e)),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _busyMenuIds.remove(menu.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return StreamBuilder<List<MenuModel>>(
      stream: widget.menuStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.wifi_off_rounded, color: colors.error, size: 42),
                  const SizedBox(height: 12),
                  Text(
                    MenuService.mapErrorMessage(snapshot.error!),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: widget.onRetry,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          );
        }

        final menus = snapshot.data ?? const <MenuModel>[];
        if (menus.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.restaurant_menu_rounded,
                    size: 46,
                    color: colors.primary.withValues(alpha: 0.7),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Belum ada data menu di koleksi menus.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tekan tombol + Tambah Menu untuk menambahkan menu pertama.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: widget.onAddMenu,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Tambah Menu'),
                  ),
                ],
              ),
            ),
          );
        }

        final availableCount = menus.where((m) => m.isTersedia).length;
        final filteredMenus = menus.where((menu) {
          switch (widget.selectedFilter) {
            case 'Tersedia':
              return menu.isTersedia;
            case 'Habis':
              return !menu.isTersedia;
            case 'Semua':
            default:
              return true;
          }
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Row(
                children: [
                  for (var i = 0; i < widget.filters.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(widget.filters[i]),
                      selected: widget.selectedFilter == widget.filters[i],
                      onSelected: (_) =>
                          widget.onFilterChanged(widget.filters[i]),
                      showCheckmark: false,
                      labelStyle: TextStyle(
                        color: widget.selectedFilter == widget.filters[i]
                            ? Colors.white
                            : colors.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                      backgroundColor: Colors.white,
                      selectedColor: colors.primary,
                      side: BorderSide(
                        color: widget.selectedFilter == widget.filters[i]
                            ? colors.primary
                            : colors.outline,
                      ),
                      shape: const StadiumBorder(),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: filteredMenus.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.filter_list_off_rounded,
                              size: 44,
                              color: colors.onSurfaceVariant
                                  .withValues(alpha: 0.7),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Tidak ada menu pada filter '
                              '"${widget.selectedFilter}".',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: colors.onSurface,
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: () => widget.onFilterChanged('Semua'),
                              child: const Text('Tampilkan Semua'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 92),
                      children: [
                        Row(
                          children: [
                            Text(
                              widget.selectedFilter == 'Semua'
                                  ? 'Daftar Menu (${menus.length})'
                                  : 'Menu ${widget.selectedFilter} '
                                      '(${filteredMenus.length})',
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '$availableCount tersedia',
                              style: const TextStyle(
                                color: Color(0xFF1A7F44),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        for (final menu in filteredMenus) ...[
                          _AdminMenuItemCard(
                            menu: menu,
                            isBusy: _busyMenuIds.contains(menu.id),
                            onToggleAvailability: (val) =>
                                _toggleAvailability(menu, val),
                            onEdit: () => widget.onEditMenu(menu),
                            onDelete: () => _confirmAndDelete(menu),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _AdminMenuItemCard extends StatelessWidget {
  const _AdminMenuItemCard({
    required this.menu,
    required this.isBusy,
    required this.onToggleAvailability,
    required this.onEdit,
    required this.onDelete,
  });

  final MenuModel menu;
  final bool isBusy;
  final ValueChanged<bool> onToggleAvailability;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final available = menu.isTersedia;

    return Container(
      padding: const EdgeInsets.all(12),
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
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MenuThumbnail(
                menu: menu,
                width: 68,
                height: 68,
                borderRadius: 14,
                iconSize: 30,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            menu.namaMenu,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: isBusy
                              ? null
                              : () => onToggleAvailability(!available),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: available
                                  ? const Color(0xFFE6F6EC)
                                  : SateKuColors.errorTint,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              available ? 'Tersedia' : 'Habis',
                              style: TextStyle(
                                color: available
                                    ? const Color(0xFF1A7F44)
                                    : SateKuColors.errorRust,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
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
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (menu.isPopular)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF4D1),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Populer',
                              style: TextStyle(
                                color: Color(0xFF7A5300),
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        if (menu.isRecommended)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: SateKuColors.warmTint,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Rekomendasi',
                              style: TextStyle(
                                color: SateKuColors.darkBrown,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (menu.deskripsi.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        menu.deskripsi,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      menu.hargaFormatted,
                      style: TextStyle(
                        color: colors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(),
          const SizedBox(height: 4),
          Row(
            children: [
              SizedBox(
                height: 32,
                child: FittedBox(
                  child: Switch(
                    value: available,
                    activeTrackColor: const Color(0xFF1A7F44),
                    onChanged: isBusy ? null : onToggleAvailability,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  isBusy
                      ? 'Menyimpan...'
                      : (available ? 'Stok Tersedia' : 'Stok Habis'),
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                onPressed: isBusy ? null : onEdit,
                tooltip: 'Edit Menu',
                icon: Icon(
                  Icons.edit_outlined,
                  color: colors.primary,
                  size: 20,
                ),
                visualDensity: VisualDensity.compact,
              ),
              IconButton(
                onPressed: isBusy ? null : onDelete,
                tooltip: 'Hapus Menu',
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: colors.error,
                  size: 20,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MenuFormSheet extends StatefulWidget {
  const _MenuFormSheet({
    required this.menuService,
    this.existingMenu,
  });

  final MenuService menuService;
  final MenuModel? existingMenu;

  @override
  State<_MenuFormSheet> createState() => _MenuFormSheetState();
}

class _MenuFormSheetState extends State<_MenuFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _imageUrlController;

  late String _selectedCategory;
  late bool _isAvailable;
  late bool _isPopular;
  late bool _isRecommended;

  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.existingMenu != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingMenu;
    _nameController = TextEditingController(text: existing?.namaMenu ?? '');
    _priceController = TextEditingController(
      text: existing != null ? existing.harga.round().toString() : '',
    );
    _descriptionController =
        TextEditingController(text: existing?.deskripsi ?? '');
    _imageUrlController = TextEditingController(text: existing?.imageUrl ?? '');

    _selectedCategory = (existing != null &&
            MenuModel.isValidCategory(existing.kategori))
        ? existing.kategori
        : MenuModel.kategoriUtama;
    _isAvailable = existing?.isTersedia ?? true;
    _isPopular = existing?.isPopular ?? false;
    _isRecommended = existing?.isRecommended ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    setState(() => _errorMessage = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final parsedPrice = MenuModel.parseFlexibleNumber(_priceController.text);
    if (parsedPrice == null || parsedPrice <= 0 || parsedPrice > 100000000) {
      setState(() => _errorMessage = 'Harga menu tidak valid.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      final existing = widget.existingMenu;
      if (existing == null) {
        await widget.menuService.createMenu(
          name: _nameController.text,
          price: parsedPrice,
          category: _selectedCategory,
          description: _descriptionController.text,
          imageUrl: _imageUrlController.text,
          isAvailable: _isAvailable,
          isPopular: _isPopular,
          isRecommended: _isRecommended,
        );
      } else {
        await widget.menuService.updateMenu(
          menuId: existing.id,
          name: _nameController.text,
          price: parsedPrice,
          category: _selectedCategory,
          description: _descriptionController.text,
          imageUrl: _imageUrlController.text,
          isAvailable: _isAvailable,
          isPopular: _isPopular,
          isRecommended: _isRecommended,
          rating: existing.rating,
          reviewCount: existing.reviewCount,
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = MenuService.mapErrorMessage(e);
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Material(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.9,
          ),
          child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.outline,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _isEditing ? 'Edit Menu' : 'Tambah Menu Baru',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed:
                            _isSaving ? null : () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(
                          color: colors.onErrorContainer,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nameController,
                    enabled: !_isSaving,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Nama Menu',
                      hintText: 'Contoh: Sate Ayam Annie',
                      prefixIcon: Icon(Icons.restaurant_menu_rounded),
                    ),
                    validator: (value) {
                      final trimmed = value?.trim() ?? '';
                      if (trimmed.isEmpty) return 'Nama menu wajib diisi.';
                      if (trimmed.length > 100) return 'Maksimal 100 karakter.';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _priceController,
                    enabled: !_isSaving,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Harga (Rp)',
                      hintText: 'Contoh: 28000',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                    validator: (value) {
                      final parsed = MenuModel.parseFlexibleNumber(value);
                      if (parsed == null || parsed <= 0) {
                        return 'Masukkan harga lebih dari 0.';
                      }
                      if (parsed > 100000000) return 'Harga terlalu besar.';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCategory,
                    decoration: const InputDecoration(
                      labelText: 'Kategori',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: [
                      for (final category in MenuModel.validCategories)
                        DropdownMenuItem(
                          value: category,
                          child: Text(category),
                        ),
                    ],
                    onChanged: _isSaving
                        ? null
                        : (value) {
                            if (value != null) {
                              setState(() => _selectedCategory = value);
                            }
                          },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _descriptionController,
                    enabled: !_isSaving,
                    maxLines: 2,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi',
                      hintText: 'Deskripsi singkat menu...',
                      prefixIcon: Icon(Icons.notes_rounded),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _imageUrlController,
                    enabled: !_isSaving,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'URL Gambar (opsional)',
                      hintText: 'https://... (kosongkan untuk aset lokal)',
                      prefixIcon: Icon(Icons.image_outlined),
                    ),
                    validator: (value) {
                      final trimmed = value?.trim() ?? '';
                      if (trimmed.isEmpty) return null;
                      if (trimmed.length > 1000) {
                        return 'URL gambar maksimal 1000 karakter.';
                      }
                      if (!trimmed.startsWith('https://') &&
                          !trimmed.startsWith('http://')) {
                        return 'URL harus diawali http:// atau https://.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Status Tersedia',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      _isAvailable ? 'Menu dapat dipesan' : 'Ditandai Habis',
                      style: const TextStyle(fontSize: 12),
                    ),
                    value: _isAvailable,
                    activeTrackColor: const Color(0xFF1A7F44),
                    onChanged: _isSaving
                        ? null
                        : (val) => setState(() => _isAvailable = val),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Menu Populer',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text(
                      'Tampil di bagian Menu Populer pada Beranda',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: _isPopular,
                    activeTrackColor: colors.primary,
                    onChanged: _isSaving
                        ? null
                        : (val) => setState(() => _isPopular = val),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Rekomendasi Untukmu',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text(
                      'Tampil di bagian Rekomendasi Untukmu pada Beranda',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: _isRecommended,
                    activeTrackColor: colors.primary,
                    onChanged: _isSaving
                        ? null
                        : (val) => setState(() => _isRecommended = val),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _isSaving ? null : _submit,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_rounded, size: 19),
                      label: Text(
                        _isSaving
                            ? 'Menyimpan...'
                            : (_isEditing ? 'Simpan Perubahan' : 'Simpan Menu'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  }
}

class _AdminOrdersTab extends StatefulWidget {
  const _AdminOrdersTab({
    required this.filters,
    required this.selectedFilter,
    required this.orders,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    required this.onFilterChanged,
  });

  final List<String> filters;
  final String selectedFilter;
  final List<OrderModel> orders;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;
  final ValueChanged<String> onFilterChanged;

  @override
  State<_AdminOrdersTab> createState() => _AdminOrdersTabState();
}

class _AdminOrdersTabState extends State<_AdminOrdersTab> {
  final Set<String> _updatingOrderIds = <String>{};

  bool _matchesFilter(OrderModel order, String filter) {
    switch (filter) {
      case 'Menunggu':
        return order.isMenunggu;
      case 'Diproses':
        return order.isDiproses;
      case 'Selesai':
        return order.isSelesai;
      case 'Semua':
      default:
        return true;
    }
  }

  Future<void> _updateOrderStatus(
    OrderModel order,
    String newStatus,
    String label,
  ) async {
    if (_updatingOrderIds.contains(order.id)) return;

    if (newStatus == OrderModel.statusDibatalkan) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Batalkan Pesanan?',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: Text(
            'Pesanan #${order.shortId} atas nama '
            '${order.namaPemesan.isNotEmpty ? order.namaPemesan : 'Pelanggan'} '
            'akan ditandai sebagai dibatalkan.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Kembali'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Batalkan'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() => _updatingOrderIds.add(order.id));
    final messenger = ScaffoldMessenger.of(context);

    try {
      await FirebaseFirestore.instance
          .collection('orders')
          .doc(order.id)
          .update({'status': newStatus});

      if (!mounted) return;
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF1A7F44),
          content: Text('Status pesanan #${order.shortId} diubah ke $label.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Theme.of(context).colorScheme.error,
          content: Text(OrderService.mapErrorMessage(e)),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _updatingOrderIds.remove(order.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              for (var i = 0; i < widget.filters.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                ChoiceChip(
                  label: Text(widget.filters[i]),
                  selected: widget.selectedFilter == widget.filters[i],
                  onSelected: (_) => widget.onFilterChanged(widget.filters[i]),
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    color: widget.selectedFilter == widget.filters[i]
                        ? Colors.white
                        : colors.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                  backgroundColor: Colors.white,
                  selectedColor: colors.primary,
                  side: BorderSide(
                    color: widget.selectedFilter == widget.filters[i]
                        ? colors.primary
                        : colors.outline,
                  ),
                  shape: const StadiumBorder(),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: Builder(
            builder: (context) {
              if (widget.isLoading) {
                return const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 12),
                      Text('Memuat antrean pesanan...'),
                    ],
                  ),
                );
              }

              if (widget.errorMessage != null) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.wifi_off_rounded,
                          color: colors.error,
                          size: 44,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          widget.errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton.icon(
                          onPressed: widget.onRetry,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final allOrders = widget.orders;
              final filteredOrders = allOrders
                  .where((o) => _matchesFilter(o, widget.selectedFilter))
                  .toList();

              if (filteredOrders.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          size: 46,
                          color: colors.onSurfaceVariant.withValues(alpha: 0.7),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          allOrders.isEmpty
                              ? 'Belum ada pesanan masuk.'
                              : 'Tidak ada pesanan pada status "${widget.selectedFilter}".',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.onSurface,
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: filteredOrders.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final order = filteredOrders[index];
                  return _AdminOrderCard(
                    order: order,
                    isUpdating: _updatingOrderIds.contains(order.id),
                    onUpdateStatus: (status, label) =>
                        _updateOrderStatus(order, status, label),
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

class _AdminOrderCard extends StatelessWidget {
  const _AdminOrderCard({
    required this.order,
    required this.isUpdating,
    required this.onUpdateStatus,
  });

  final OrderModel order;
  final bool isUpdating;
  final void Function(String newStatus, String label) onUpdateStatus;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final customerName =
        order.namaPemesan.isNotEmpty ? order.namaPemesan : 'Pelanggan';
    final orderTypeText = order.tipePesanan.isNotEmpty
        ? (order.nomorMeja.isNotEmpty
            ? '${order.tipePesanan} • ${order.nomorMeja}'
            : order.tipePesanan)
        : '-';

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outline),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4B3728).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '#${order.shortId} • ${OrderModel.formatDateTime(order.createdAt)}',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OrderStatusBadge(status: order.status),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                order.tipePesanan == OrderModel.tipeDineIn
                    ? Icons.table_restaurant_outlined
                    : Icons.takeout_dining_outlined,
                size: 16,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  orderTypeText,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(),
          const SizedBox(height: 10),
          for (var i = 0; i < order.items.length; i++) ...[
            if (i > 0) const SizedBox(height: 5),
            Row(
              children: [
                Text(
                  '${order.items[i].qty}×',
                  style: TextStyle(
                    color: colors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    order.items[i].namaMenu,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  MenuModel.formatRupiah(order.items[i].subtotal),
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
          if (order.catatan.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF6F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.outline),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.sticky_note_2_outlined,
                    size: 16,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      order.catatan,
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                'Total (${order.totalPorsi} porsi)',
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                order.totalHargaFormatted,
                style: TextStyle(
                  color: colors.primary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          if (order.isMenunggu || order.isDiproses) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 42,
                    child: OutlinedButton(
                      onPressed: isUpdating
                          ? null
                          : () => onUpdateStatus(
                                OrderModel.statusDibatalkan,
                                'Dibatalkan',
                              ),
                      child: const Text('Batalkan'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 42,
                    child: ElevatedButton.icon(
                      onPressed: isUpdating
                          ? null
                          : () => order.isMenunggu
                              ? onUpdateStatus(
                                  OrderModel.statusDiproses,
                                  'Diproses',
                                )
                              : onUpdateStatus(
                                  OrderModel.statusSelesai,
                                  'Selesai',
                                ),
                      icon: isUpdating
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Icon(
                              order.isMenunggu
                                  ? Icons.local_fire_department_rounded
                                  : Icons.check_circle_rounded,
                              size: 17,
                            ),
                      label: Text(order.isMenunggu ? 'Proses' : 'Selesai'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AdminProfileTab extends StatelessWidget {
  const _AdminProfileTab({
    required this.user,
    required this.isSigningOut,
    required this.onSignOut,
  });

  final UserModel user;
  final bool isSigningOut;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final initial =
        user.nama.trim().isNotEmpty ? user.nama.trim()[0].toUpperCase() : 'A';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(24),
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
                        'ADMIN',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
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
    );
  }
}
