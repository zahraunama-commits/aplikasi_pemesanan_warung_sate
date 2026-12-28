import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/models/menu_model.dart';
import 'package:flutter_kelompok_keren/models/order_model.dart';
import 'package:flutter_kelompok_keren/models/user_model.dart';
import 'package:flutter_kelompok_keren/services/menu_service.dart';
import 'package:flutter_kelompok_keren/services/order_service.dart';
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
  });

  final UserModel user;
  final bool isSigningOut;
  final VoidCallback onSignOut;
  final MenuService? menuService;

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  late final MenuService _menuService;
  late Stream<List<MenuModel>> _menuStream;

  int _selectedIndex = 0;
  String _selectedOrderFilter = 'Semua';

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

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final initial = widget.user.nama.trim().isNotEmpty
        ? widget.user.nama.trim()[0].toUpperCase()
        : 'A';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: [
          _AdminRedHeader(
            title: _pageTitle,
            initial: initial,
            isSigningOut: widget.isSigningOut,
            onSignOut: widget.onSignOut,
          ),
          Expanded(
            child: IndexedStack(
              index: _selectedIndex,
              children: [
                _AdminDashboardTab(
                  menuStream: _menuStream,
                  onSeeMenus: () => setState(() => _selectedIndex = 1),
                  onSeeOrders: () => setState(() => _selectedIndex = 2),
                ),
                _AdminMenuListTab(
                  menuStream: _menuStream,
                  onRetry: () => setState(
                    () => _menuStream = _menuService.watchMenus(),
                  ),
                ),
                _AdminOrdersTab(
                  filters: _orderFilters,
                  selectedFilter: _selectedOrderFilter,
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
    final colors = Theme.of(context).colorScheme;
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      padding: EdgeInsets.fromLTRB(18, topPadding + 14, 16, 16),
      decoration: BoxDecoration(
        color: colors.primary,
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.18),
            blurRadius: 12,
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
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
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
            backgroundColor: colors.secondary,
            child: Text(
              initial,
              style: TextStyle(
                color: colors.onSurface,
                fontWeight: FontWeight.w800,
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
    required this.onSeeMenus,
    required this.onSeeOrders,
  });

  final Stream<List<MenuModel>> menuStream;
  final VoidCallback onSeeMenus;
  final VoidCallback onSeeOrders;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return StreamBuilder<List<MenuModel>>(
      stream: menuStream,
      builder: (context, snapshot) {
        final menus = snapshot.data ?? const <MenuModel>[];
        final totalMenus = menus.length;
        final availableMenus = menus.where((m) => m.isTersedia).length;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.restaurant_menu_rounded,
                    iconBg: colors.primaryContainer,
                    iconColor: colors.primary,
                    badgeText: 'live',
                    value: snapshot.hasData ? '$totalMenus' : '—',
                    label: 'Total Menu',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.check_circle_outline_rounded,
                    iconBg: const Color(0xFFE6F6EC),
                    iconColor: const Color(0xFF1A7F44),
                    badgeText: 'tersedia',
                    value: snapshot.hasData ? '$availableMenus' : '—',
                    label: 'Menu Tersedia',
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
                    iconBg: colors.secondaryContainer,
                    iconColor: const Color(0xFFB87800),
                    badgeText: 'Fitur 4B',
                    value: '—',
                    label: 'Menunggu',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.local_fire_department_rounded,
                    iconBg: colors.primaryContainer,
                    iconColor: colors.primary,
                    badgeText: 'Fitur 4B',
                    value: '—',
                    label: 'Diproses',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: colors.outline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Penjualan Mingguan',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colors.secondaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Pratinjau Fitur 4B',
                          style: TextStyle(
                            color: colors.onSecondaryContainer,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const _WeeklyPreviewBars(),
                ],
              ),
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
              subtitle: 'Pengelolaan status pesanan akan aktif di Fitur 4B',
              onTap: onSeeOrders,
            ),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.badgeText,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String badgeText;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const Spacer(),
              Text(
                badgeText,
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyPreviewBars extends StatelessWidget {
  const _WeeklyPreviewBars();

  static const _days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  static const _heights = [0.46, 0.34, 0.62, 0.50, 0.72, 0.94, 0.78];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SizedBox(
      height: 120,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (var i = 0; i < _days.length; i++)
            Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  width: 24,
                  height: 86 * _heights[i],
                  decoration: BoxDecoration(
                    color: i == 5 ? colors.primary : colors.secondary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _days[i],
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

class _AdminMenuListTab extends StatelessWidget {
  const _AdminMenuListTab({
    required this.menuStream,
    required this.onRetry,
  });

  final Stream<List<MenuModel>> menuStream;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return StreamBuilder<List<MenuModel>>(
      stream: menuStream,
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
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          );
        }

        final menus = snapshot.data ?? const <MenuModel>[];
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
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
                      'Tambah, edit, toggle stok, dan hapus menu akan '
                      'diaktifkan pada tahap Fitur 4B.',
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
            const SizedBox(height: 14),
            if (menus.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Text(
                  'Belum ada data menu di koleksi menus.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
              )
            else
              for (final menu in menus) ...[
                MenuCard(
                  menu: menu,
                  quantityInCart: 0,
                  showAddButton: false,
                  onAddToCart: () {},
                ),
                const SizedBox(height: 10),
              ],
          ],
        );
      },
    );
  }
}

class _AdminOrdersTab extends StatefulWidget {
  const _AdminOrdersTab({
    required this.filters,
    required this.selectedFilter,
    required this.onFilterChanged,
  });

  final List<String> filters;
  final String selectedFilter;
  final ValueChanged<String> onFilterChanged;

  @override
  State<_AdminOrdersTab> createState() => _AdminOrdersTabState();
}

class _AdminOrdersTabState extends State<_AdminOrdersTab> {
  late Stream<QuerySnapshot<Map<String, dynamic>>> _ordersStream;
  final Set<String> _updatingOrderIds = <String>{};

  @override
  void initState() {
    super.initState();
    _ordersStream = _createOrdersStream();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> _createOrdersStream() {
    return FirebaseFirestore.instance
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  void _retryStream() {
    setState(() {
      _ordersStream = _createOrdersStream();
    });
  }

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
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _ordersStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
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

              if (snapshot.hasError) {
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
                          OrderService.mapErrorMessage(snapshot.error!),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton.icon(
                          onPressed: _retryStream,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final docs = snapshot.data?.docs ?? const [];
              final allOrders = <OrderModel>[];
              for (final doc in docs) {
                final parsed = OrderModel.tryFromFirestore(doc);
                if (parsed != null) {
                  allOrders.add(parsed);
                }
              }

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
