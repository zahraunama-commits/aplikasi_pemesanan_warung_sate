import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/models/admin_analytics.dart';
import 'package:flutter_kelompok_keren/models/menu_model.dart';
import 'package:flutter_kelompok_keren/models/order_model.dart';
import 'package:flutter_kelompok_keren/models/user_model.dart';
import 'package:flutter_kelompok_keren/services/menu_service.dart';
import 'package:flutter_kelompok_keren/services/order_service.dart';
import 'package:flutter_kelompok_keren/services/user_service.dart';
import 'package:flutter_kelompok_keren/widgets/menu_card.dart';

/// Panel Admin Warung Sate Ayam Annie yang terhubung secara real-time ke
/// Cloud Firestore (`menus`, `orders`, dan `users`).
///
/// Seluruh aksi tulis status pesanan mengikuti `firestore.rules`
/// (`Menunggu`, `Diproses`, `Selesai`, `Dibatalkan`).
class AdminHomePage extends StatefulWidget {
  const AdminHomePage({
    super.key,
    required this.user,
    required this.isSigningOut,
    required this.onSignOut,
    this.menuService,
    this.orderService,
    this.userService,
  });

  final UserModel user;
  final bool isSigningOut;
  final VoidCallback onSignOut;
  final MenuService? menuService;
  final OrderService? orderService;
  final UserService? userService;

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  late final MenuService _menuService;
  late final OrderService _orderService;
  late final UserService _userService;

  late Stream<List<MenuModel>> _menuStream;
  late Stream<List<OrderModel>> _orderStream;
  late Stream<List<UserModel>> _userStream;

  int _selectedIndex = 0;
  String _selectedOrderFilter = OrderModel.filterSemua;
  String _customerQuery = '';
  final TextEditingController _customerSearchController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    _menuService = widget.menuService ?? MenuService();
    _orderService = widget.orderService ?? OrderService();
    _userService = widget.userService ?? UserService();

    _menuStream = _menuService.watchMenus();
    _orderStream = _orderService.watchOrders();
    _userStream = _userService.watchUsers();

    _customerSearchController.addListener(_onCustomerSearchChanged);
  }

  @override
  void dispose() {
    _customerSearchController.removeListener(_onCustomerSearchChanged);
    _customerSearchController.dispose();
    super.dispose();
  }

  void _onCustomerSearchChanged() {
    final next = _customerSearchController.text;
    if (next == _customerQuery) return;
    setState(() => _customerQuery = next);
  }

  void _retryMenus() {
    setState(() => _menuStream = _menuService.watchMenus());
  }

  void _retryOrders() {
    setState(() => _orderStream = _orderService.watchOrders());
  }

  void _retryUsers() {
    setState(() => _userStream = _userService.watchUsers());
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
        return 'Kelola Pelanggan';
      case 4:
      default:
        return 'Profil Admin';
    }
  }

  Future<bool> _updateOrderStatus(OrderModel order, String newStatus) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _orderService.updateOrderStatus(
        orderId: order.id,
        status: newStatus,
      );
      if (!mounted) return true;
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Status pesanan #${order.shortId} diperbarui menjadi "$newStatus".',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return true;
    } on OrderFailure catch (e) {
      if (!mounted) return false;
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return false;
    }
  }

  void _openOrderDetailSheet(OrderModel order) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _OrderDetailSheet(
        order: order,
        onUpdateStatus: (newStatus) => _updateOrderStatus(order, newStatus),
      ),
    );
  }

  void _openCustomerDetailSheet(CustomerSummary summary) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _CustomerDetailSheet(
        summary: summary,
        onOpenOrder: (order) {
          Navigator.of(context).pop();
          _openOrderDetailSheet(order);
        },
      ),
    );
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
                  orderStream: _orderStream,
                  userStream: _userStream,
                  menuStream: _menuStream,
                  onRetryOrders: _retryOrders,
                  onRetryUsers: _retryUsers,
                  onSeeMenus: () => setState(() => _selectedIndex = 1),
                  onSeeOrders: () => setState(() => _selectedIndex = 2),
                  onSeePendingOrders: () => setState(() {
                    _selectedOrderFilter = OrderModel.filterPending;
                    _selectedIndex = 2;
                  }),
                  onSeeCustomers: () => setState(() => _selectedIndex = 3),
                  onOrderTap: _openOrderDetailSheet,
                ),
                _AdminMenuListTab(
                  menuStream: _menuStream,
                  onRetry: _retryMenus,
                ),
                _AdminOrdersTab(
                  orderStream: _orderStream,
                  selectedFilter: _selectedOrderFilter,
                  onFilterChanged: (filter) {
                    setState(() => _selectedOrderFilter = filter);
                  },
                  onRetry: _retryOrders,
                  onOrderTap: _openOrderDetailSheet,
                  onQuickStatusChange: _updateOrderStatus,
                ),
                _AdminCustomersTab(
                  userStream: _userStream,
                  orderStream: _orderStream,
                  searchController: _customerSearchController,
                  searchQuery: _customerQuery,
                  onClearSearch: () => _customerSearchController.clear(),
                  onRetryUsers: _retryUsers,
                  onRetryOrders: _retryOrders,
                  onCustomerTap: _openCustomerDetailSheet,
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
        child: StreamBuilder<List<OrderModel>>(
          stream: _orderStream,
          builder: (context, snapshot) {
            final pendingCount = (snapshot.data ?? const <OrderModel>[])
                .where((o) => o.isPending)
                .length;
            return NavigationBar(
              selectedIndex: _selectedIndex,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              onDestinationSelected: (index) {
                setState(() => _selectedIndex = index);
              },
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard_rounded),
                  label: 'Dasbor',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.restaurant_menu_outlined),
                  selectedIcon: Icon(Icons.restaurant_menu_rounded),
                  label: 'Menu',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: pendingCount > 0,
                    backgroundColor: colors.primary,
                    textColor: Colors.white,
                    label: Text(pendingCount > 99 ? '99+' : '$pendingCount'),
                    child: const Icon(Icons.receipt_long_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: pendingCount > 0,
                    backgroundColor: colors.primary,
                    textColor: Colors.white,
                    label: Text(pendingCount > 99 ? '99+' : '$pendingCount'),
                    child: const Icon(Icons.receipt_long_rounded),
                  ),
                  label: 'Pesanan',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.people_outline_rounded),
                  selectedIcon: Icon(Icons.people_rounded),
                  label: 'Pelanggan',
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

// -----------------------------------------------------------------------------
// Header & Helper Formatting
// -----------------------------------------------------------------------------

const List<String> _shortMonths = [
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

String _formatDateTime(DateTime? dateTime) {
  if (dateTime == null) return 'Waktu tidak tersedia';
  final local = dateTime.toLocal();
  final month = _shortMonths[local.month - 1];
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${local.day} $month, $hour:$minute';
}

String _formatDateOnly(DateTime? dateTime) {
  if (dateTime == null) return '—';
  final local = dateTime.toLocal();
  final month = _shortMonths[local.month - 1];
  return '${local.day} $month ${local.year}';
}

String _formatCompactRupiah(double value) {
  if (value <= 0) return '0';
  if (value >= 1000000) {
    final millions = value / 1000000;
    final formatted = millions >= 10
        ? millions.toStringAsFixed(0)
        : millions.toStringAsFixed(1).replaceAll('.', ',');
    return '${formatted}jt';
  }
  if (value >= 1000) {
    return '${(value / 1000).round()}rb';
  }
  return value.round().toString();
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

// -----------------------------------------------------------------------------
// Tab 0: Dasbor Admin (Real-time orders & users)
// -----------------------------------------------------------------------------

class _AdminDashboardTab extends StatelessWidget {
  const _AdminDashboardTab({
    required this.orderStream,
    required this.userStream,
    required this.menuStream,
    required this.onRetryOrders,
    required this.onRetryUsers,
    required this.onSeeMenus,
    required this.onSeeOrders,
    required this.onSeePendingOrders,
    required this.onSeeCustomers,
    required this.onOrderTap,
  });

  final Stream<List<OrderModel>> orderStream;
  final Stream<List<UserModel>> userStream;
  final Stream<List<MenuModel>> menuStream;
  final VoidCallback onRetryOrders;
  final VoidCallback onRetryUsers;
  final VoidCallback onSeeMenus;
  final VoidCallback onSeeOrders;
  final VoidCallback onSeePendingOrders;
  final VoidCallback onSeeCustomers;
  final ValueChanged<OrderModel> onOrderTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return StreamBuilder<List<OrderModel>>(
      stream: orderStream,
      builder: (context, orderSnapshot) {
        return StreamBuilder<List<UserModel>>(
          stream: userStream,
          builder: (context, userSnapshot) {
            final waitingInitial =
                orderSnapshot.connectionState == ConnectionState.waiting &&
                    !orderSnapshot.hasData &&
                    userSnapshot.connectionState == ConnectionState.waiting &&
                    !userSnapshot.hasData;

            if (waitingInitial) {
              return const Center(child: CircularProgressIndicator());
            }

            if (orderSnapshot.hasError && !orderSnapshot.hasData) {
              return _ErrorStateView(
                message: OrderService.mapErrorMessage(orderSnapshot.error!),
                onRetry: onRetryOrders,
              );
            }

            final orders = orderSnapshot.data ?? const <OrderModel>[];
            final users = userSnapshot.data ?? const <UserModel>[];
            final stats = AdminDashboardStats.compute(
              orders: orders,
              users: users,
            );

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                if (userSnapshot.hasError) ...[
                  _InlineWarningBanner(
                    message: UserService.mapErrorMessage(userSnapshot.error!),
                    actionLabel: 'Muat Ulang',
                    onAction: onRetryUsers,
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: Icons.payments_outlined,
                        iconBg: const Color(0xFFE6F6EC),
                        iconColor: const Color(0xFF1A7F44),
                        badgeText: 'hari ini',
                        value: orderSnapshot.hasData
                            ? stats.pendapatanHariIniFormatted
                            : '—',
                        label: 'Pendapatan Hari Ini',
                        compactValue: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.receipt_long_rounded,
                        iconBg: colors.primaryContainer,
                        iconColor: colors.primary,
                        badgeText: '${stats.pesananHariIni} hari ini',
                        value: orderSnapshot.hasData
                            ? '${stats.totalPesanan}'
                            : '—',
                        label: 'Pesanan',
                        onTap: onSeeOrders,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: Icons.people_outline_rounded,
                        iconBg: const Color(0xFFE8F1FD),
                        iconColor: const Color(0xFF1D4ED8),
                        badgeText: 'aktif',
                        value: userSnapshot.hasData
                            ? '${stats.totalPelanggan}'
                            : '—',
                        label: 'Pelanggan',
                        onTap: onSeeCustomers,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.hourglass_top_rounded,
                        iconBg: colors.secondaryContainer,
                        iconColor: const Color(0xFFB87800),
                        badgeText: stats.pesananMenunggu > 0
                            ? 'perlu cek'
                            : 'aman',
                        value: orderSnapshot.hasData
                            ? '${stats.pesananMenunggu}'
                            : '—',
                        label: 'Menunggu',
                        onTap: onSeePendingOrders,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _WeeklySalesCard(
                  weeklySales: stats.weeklySales,
                  totalLabel: stats.totalPendapatanMingguanFormatted,
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Text(
                      'Pesanan Terbaru',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: onSeeOrders,
                      child: const Text('Lihat Semua'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (stats.recentOrders.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: colors.outline),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          size: 36,
                          color: colors.onSurfaceVariant.withValues(alpha: 0.7),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Belum ada pesanan masuk.',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Pesanan baru dari koleksi orders akan tampil otomatis di sini.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  for (final order in stats.recentOrders) ...[
                    _RecentOrderTile(
                      order: order,
                      onTap: () => onOrderTap(order),
                    ),
                    const SizedBox(height: 10),
                  ],
                const SizedBox(height: 10),
                Text(
                  'Aksi Cepat',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                StreamBuilder<List<MenuModel>>(
                  stream: menuStream,
                  builder: (context, menuSnapshot) {
                    final menus = menuSnapshot.data ?? const <MenuModel>[];
                    final available =
                        menus.where((m) => m.isTersedia).length;
                    final subtitle = menuSnapshot.hasData
                        ? '$available/${menus.length} menu tersedia secara real-time'
                        : 'Pantau status tersedia/habis secara real-time';
                    return _QuickActionCard(
                      icon: Icons.restaurant_menu_rounded,
                      title: 'Daftar Menu',
                      subtitle: subtitle,
                      onTap: onSeeMenus,
                    );
                  },
                ),
                const SizedBox(height: 10),
                _QuickActionCard(
                  icon: Icons.people_rounded,
                  title: 'Kelola Pelanggan',
                  subtitle: userSnapshot.hasData
                      ? '${stats.totalPelanggan} pelanggan terdaftar & riwayat belanja'
                      : 'Lihat kontak, total pesanan, dan belanja pelanggan',
                  onTap: onSeeCustomers,
                ),
              ],
            );
          },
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
    this.compactValue = false,
    this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String badgeText;
  final String value;
  final String label;
  final bool compactValue;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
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
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      badgeText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: compactValue ? 19 : 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeeklySalesCard extends StatelessWidget {
  const _WeeklySalesCard({
    required this.weeklySales,
    required this.totalLabel,
  });

  final List<DailySalesPoint> weeklySales;
  final String totalLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final maxRevenue = weeklySales.fold<double>(
      0,
      (max, point) => point.revenue > max ? point.revenue : max,
    );
    final hasSales = maxRevenue > 0;

    return Container(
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Penjualan Mingguan',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Minggu ini · non-batal',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  totalLabel,
                  style: TextStyle(
                    color: colors.onSecondaryContainer,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 132,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                for (final point in weeklySales)
                  _WeeklyBarColumn(
                    point: point,
                    heightFactor:
                        hasSales ? (point.revenue / maxRevenue) : 0.0,
                  ),
              ],
            ),
          ),
          if (!hasSales) ...[
            const SizedBox(height: 10),
            Center(
              child: Text(
                'Belum ada transaksi pada minggu ini.',
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WeeklyBarColumn extends StatelessWidget {
  const _WeeklyBarColumn({
    required this.point,
    required this.heightFactor,
  });

  final DailySalesPoint point;
  final double heightFactor;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final barHeight = point.revenue > 0 ? (10 + 72 * heightFactor) : 6.0;
    final barColor = point.revenue <= 0
        ? const Color(0xFFEEE8E2)
        : point.isToday
            ? colors.primary
            : colors.secondary;

    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            point.revenue > 0 ? _formatCompactRupiah(point.revenue) : '',
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: TextStyle(
              color: point.isToday ? colors.primary : colors.onSurfaceVariant,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            width: 22,
            height: barHeight,
            decoration: BoxDecoration(
              color: barColor,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            point.dayLabel,
            style: TextStyle(
              color: point.isToday ? colors.primary : colors.onSurfaceVariant,
              fontSize: 11,
              fontWeight: point.isToday ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentOrderTile extends StatelessWidget {
  const _RecentOrderTile({
    required this.order,
    required this.onTap,
  });

  final OrderModel order;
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
                child: Icon(
                  Icons.receipt_long_rounded,
                  color: colors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            order.namaPemesan,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _OrderStatusBadge(order: order),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '#${order.shortId} · ${order.tipeDanMejaLabel} · ${order.totalItemQty} item',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          order.totalHargaFormatted,
                          style: TextStyle(
                            color: colors.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          _formatDateTime(order.createdAt),
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 11,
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

// -----------------------------------------------------------------------------
// Tab 1: Daftar Menu (tetap menggunakan MenuService)
// -----------------------------------------------------------------------------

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
          return _ErrorStateView(
            message: MenuService.mapErrorMessage(snapshot.error!),
            onRetry: onRetry,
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
                      'diaktifkan pada tahap berikutnya.',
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

// -----------------------------------------------------------------------------
// Tab 2: Kelola Pesanan (Real-time filter & update status)
// -----------------------------------------------------------------------------

class _AdminOrdersTab extends StatelessWidget {
  const _AdminOrdersTab({
    required this.orderStream,
    required this.selectedFilter,
    required this.onFilterChanged,
    required this.onRetry,
    required this.onOrderTap,
    required this.onQuickStatusChange,
  });

  final Stream<List<OrderModel>> orderStream;
  final String selectedFilter;
  final ValueChanged<String> onFilterChanged;
  final VoidCallback onRetry;
  final ValueChanged<OrderModel> onOrderTap;
  final Future<bool> Function(OrderModel order, String newStatus)
      onQuickStatusChange;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return StreamBuilder<List<OrderModel>>(
      stream: orderStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return _ErrorStateView(
            message: OrderService.mapErrorMessage(snapshot.error!),
            onRetry: onRetry,
          );
        }

        final allOrders = snapshot.data ?? const <OrderModel>[];
        final filteredOrders = allOrders
            .where((order) => order.matchesFilter(selectedFilter))
            .toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: Row(
                children: [
                  for (var i = 0;
                      i < OrderModel.adminFilterTabs.length;
                      i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Builder(
                      builder: (_) {
                        final filter = OrderModel.adminFilterTabs[i];
                        final count = allOrders
                            .where((order) => order.matchesFilter(filter))
                            .length;
                        final selected = selectedFilter == filter;
                        return ChoiceChip(
                          label: Text('$filter ($count)'),
                          selected: selected,
                          onSelected: (_) => onFilterChanged(filter),
                          showCheckmark: false,
                          labelStyle: TextStyle(
                            color: selected
                                ? Colors.white
                                : colors.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                          backgroundColor: Colors.white,
                          selectedColor: colors.primary,
                          side: BorderSide(
                            color: selected ? colors.primary : colors.outline,
                          ),
                          shape: const StadiumBorder(),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
            if (selectedFilter == OrderModel.filterDiantar)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                child: _InlineInfoBanner(
                  message: 'Aturan Firestore saat ini mendukung status '
                      'Menunggu, Diproses, Selesai, dan Dibatalkan. '
                      'Tab Diantar menampilkan dokumen berstatus "Diantar" bila ada.',
                ),
              ),
            Expanded(
              child: filteredOrders.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.inbox_outlined,
                              size: 46,
                              color: colors.onSurfaceVariant
                                  .withValues(alpha: 0.7),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              allOrders.isEmpty
                                  ? 'Belum ada pesanan di Firestore.'
                                  : 'Tidak ada pesanan pada filter "$selectedFilter".',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: colors.onSurface,
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              allOrders.isEmpty
                                  ? 'Tambahkan pesanan melalui aplikasi pelanggan atau contoh seed di docs/firestore-seed-example.json.'
                                  : 'Pilih tab "Semua" untuk melihat pesanan pada status lainnya.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: colors.onSurfaceVariant,
                                fontSize: 13,
                              ),
                            ),
                            if (selectedFilter != OrderModel.filterSemua &&
                                allOrders.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              OutlinedButton(
                                onPressed: () =>
                                    onFilterChanged(OrderModel.filterSemua),
                                child: const Text('Tampilkan Semua'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: filteredOrders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final order = filteredOrders[index];
                        return _AdminOrderCard(
                          order: order,
                          onTap: () => onOrderTap(order),
                          onQuickStatusChange: (status) =>
                              onQuickStatusChange(order, status),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _AdminOrderCard extends StatefulWidget {
  const _AdminOrderCard({
    required this.order,
    required this.onTap,
    required this.onQuickStatusChange,
  });

  final OrderModel order;
  final VoidCallback onTap;
  final Future<bool> Function(String newStatus) onQuickStatusChange;

  @override
  State<_AdminOrderCard> createState() => _AdminOrderCardState();
}

class _AdminOrderCardState extends State<_AdminOrderCard> {
  bool _isUpdating = false;

  Future<void> _advanceStatus(String nextStatus) async {
    if (_isUpdating) return;
    setState(() => _isUpdating = true);
    try {
      await widget.onQuickStatusChange(nextStatus);
    } finally {
      if (mounted) {
        setState(() => _isUpdating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final order = widget.order;
    final nextStatus = order.nextAllowedStatus;
    final nextLabel = nextStatus == OrderModel.statusDiproses
        ? 'Proses'
        : nextStatus == OrderModel.statusSelesai
            ? 'Selesaikan'
            : null;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: colors.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    '#${order.shortId}',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _formatDateTime(order.createdAt),
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 11.5,
                    ),
                  ),
                  const Spacer(),
                  _OrderStatusBadge(order: order),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                order.namaPemesan,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    order.tipePesanan == 'Dine-in'
                        ? Icons.table_restaurant_outlined
                        : Icons.takeout_dining_outlined,
                    size: 15,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    order.tipeDanMejaLabel,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '· ${order.totalItemQty} porsi',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                order.itemSummary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
              if (order.catatan.isNotEmpty) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6F2ED),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Catatan: ${order.catatan}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total',
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          order.totalHargaFormatted,
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    onPressed: _isUpdating ? null : widget.onTap,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      textStyle: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: const Text('Detail'),
                  ),
                  if (nextStatus != null && nextLabel != null) ...[
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _isUpdating
                          ? null
                          : () => _advanceStatus(nextStatus),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        textStyle: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: _isUpdating
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(nextLabel),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderStatusBadge extends StatelessWidget {
  const _OrderStatusBadge({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;

    if (order.isPending) {
      bg = const Color(0xFFFFF4D1);
      fg = const Color(0xFF8A5A00);
    } else if (order.isDiproses) {
      bg = const Color(0xFFE8F1FD);
      fg = const Color(0xFF1D4ED8);
    } else if (order.isDiantar) {
      bg = const Color(0xFFE6F6F5);
      fg = const Color(0xFF0F766E);
    } else if (order.isSelesai) {
      bg = const Color(0xFFE6F6EC);
      fg = const Color(0xFF1A7F44);
    } else {
      bg = const Color(0xFFFDECEC);
      fg = const Color(0xFFC92A2A);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        order.statusLabel,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _OrderDetailSheet extends StatefulWidget {
  const _OrderDetailSheet({
    required this.order,
    required this.onUpdateStatus,
  });

  final OrderModel order;
  final Future<bool> Function(String newStatus) onUpdateStatus;

  @override
  State<_OrderDetailSheet> createState() => _OrderDetailSheetState();
}

class _OrderDetailSheetState extends State<_OrderDetailSheet> {
  late String _currentStatus;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.order.status;
  }

  Future<void> _selectStatus(String status) async {
    if (_isSaving || status == _currentStatus) return;
    setState(() => _isSaving = true);
    final success = await widget.onUpdateStatus(status);
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      if (success) {
        _currentStatus = status;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final order = widget.order;
    final previewOrder = OrderModel(
      id: order.id,
      userId: order.userId,
      namaPemesan: order.namaPemesan,
      nomorMeja: order.nomorMeja,
      tipePesanan: order.tipePesanan,
      items: order.items,
      totalHarga: order.totalHarga,
      catatan: order.catatan,
      status: _currentStatus,
      createdAt: order.createdAt,
    );

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pesanan #${order.shortId}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatDateTime(order.createdAt),
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _OrderStatusBadge(order: previewOrder),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF6F2),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.outline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _DetailKeyValue(
                      label: 'Pemesan',
                      value: order.namaPemesan,
                    ),
                    const SizedBox(height: 6),
                    _DetailKeyValue(
                      label: 'Tipe',
                      value: order.tipeDanMejaLabel,
                    ),
                    if (order.catatan.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      _DetailKeyValue(
                        label: 'Catatan',
                        value: order.catatan,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Rincian Menu',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              for (final item in order.items) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.namaMenu,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            Text(
                              '${item.qty} × ${item.hargaFormatted}',
                              style: TextStyle(
                                color: colors.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        item.subtotalFormatted,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 6),
              const Divider(),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Text(
                    'Total Pesanan',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    order.totalHargaFormatted,
                    style: TextStyle(
                      color: colors.primary,
                      fontWeight: FontWeight.w800,
                      fontSize: 16.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Text(
                    'Ubah Status Pesanan',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (_isSaving) ...[
                    const SizedBox(width: 8),
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Tersimpan langsung ke Firestore sesuai aturan database '
                '(Menunggu, Diproses, Selesai, Dibatalkan).',
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 11.5,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final status in OrderModel.allowedStatuses)
                    ChoiceChip(
                      label: Text(status),
                      selected: _currentStatus == status,
                      onSelected: _isSaving
                          ? null
                          : (_) => _selectStatus(status),
                      showCheckmark: false,
                      labelStyle: TextStyle(
                        color: _currentStatus == status
                            ? Colors.white
                            : colors.onSurface,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                      backgroundColor: Colors.white,
                      selectedColor: status == OrderModel.statusDibatalkan
                          ? colors.error
                          : colors.primary,
                      side: BorderSide(
                        color: _currentStatus == status
                            ? (status == OrderModel.statusDibatalkan
                                ? colors.error
                                : colors.primary)
                            : colors.outline,
                      ),
                      shape: const StadiumBorder(),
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

class _DetailKeyValue extends StatelessWidget {
  const _DetailKeyValue({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Tab 3: Kelola Pelanggan (Real-time users + agregat orders)
// -----------------------------------------------------------------------------

class _AdminCustomersTab extends StatelessWidget {
  const _AdminCustomersTab({
    required this.userStream,
    required this.orderStream,
    required this.searchController,
    required this.searchQuery,
    required this.onClearSearch,
    required this.onRetryUsers,
    required this.onRetryOrders,
    required this.onCustomerTap,
  });

  final Stream<List<UserModel>> userStream;
  final Stream<List<OrderModel>> orderStream;
  final TextEditingController searchController;
  final String searchQuery;
  final VoidCallback onClearSearch;
  final VoidCallback onRetryUsers;
  final VoidCallback onRetryOrders;
  final ValueChanged<CustomerSummary> onCustomerTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return StreamBuilder<List<UserModel>>(
      stream: userStream,
      builder: (context, userSnapshot) {
        return StreamBuilder<List<OrderModel>>(
          stream: orderStream,
          builder: (context, orderSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting &&
                !userSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            if (userSnapshot.hasError) {
              return _ErrorStateView(
                message: UserService.mapErrorMessage(userSnapshot.error!),
                onRetry: onRetryUsers,
              );
            }

            final users = userSnapshot.data ?? const <UserModel>[];
            final orders = orderSnapshot.data ?? const <OrderModel>[];
            final allSummaries = CustomerSummary.buildList(
              users: users,
              orders: orders,
            );
            final filteredSummaries = allSummaries
                .where((s) => s.matchesQuery(searchQuery))
                .toList();

            final totalCustomerSpend = allSummaries.fold<double>(
              0,
              (sum, item) => sum + item.totalSpend,
            );
            final activeBuyers =
                allSummaries.where((s) => s.totalOrders > 0).length;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _MiniMetricCard(
                              label: 'Total Pelanggan',
                              value: '${allSummaries.length}',
                              color: const Color(0xFF1D4ED8),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _MiniMetricCard(
                              label: 'Pernah Pesan',
                              value: '$activeBuyers',
                              color: const Color(0xFF1A7F44),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _MiniMetricCard(
                              label: 'Total Belanja',
                              value: _formatCompactRupiah(totalCustomerSpend),
                              prefix: 'Rp ',
                              color: colors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: searchController,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.white,
                          hintText: 'Cari nama atau email pelanggan...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: searchQuery.isNotEmpty
                              ? IconButton(
                                  onPressed: onClearSearch,
                                  tooltip: 'Hapus pencarian',
                                  icon: const Icon(Icons.close_rounded),
                                )
                              : null,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                      ),
                      if (orderSnapshot.hasError) ...[
                        const SizedBox(height: 10),
                        _InlineWarningBanner(
                          message:
                              OrderService.mapErrorMessage(orderSnapshot.error!),
                          actionLabel: 'Muat Ulang',
                          onAction: onRetryOrders,
                        ),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: filteredSummaries.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  searchQuery.isEmpty
                                      ? Icons.people_outline_rounded
                                      : Icons.search_off_rounded,
                                  size: 44,
                                  color: colors.onSurfaceVariant
                                      .withValues(alpha: 0.7),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  allSummaries.isEmpty
                                      ? 'Belum ada pelanggan terdaftar.'
                                      : 'Pelanggan tidak ditemukan.',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  allSummaries.isEmpty
                                      ? 'Data akun role "customer" pada koleksi users akan muncul di sini.'
                                      : 'Coba gunakan kata kunci nama atau email lain.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: colors.onSurfaceVariant,
                                    fontSize: 13,
                                  ),
                                ),
                                if (searchQuery.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  OutlinedButton(
                                    onPressed: onClearSearch,
                                    child: const Text('Reset Pencarian'),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: filteredSummaries.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final summary = filteredSummaries[index];
                            return _CustomerCard(
                              summary: summary,
                              onTap: () => onCustomerTap(summary),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _MiniMetricCard extends StatelessWidget {
  const _MiniMetricCard({
    required this.label,
    required this.value,
    required this.color,
    this.prefix = '',
  });

  final String label;
  final String value;
  final String prefix;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '$prefix$value',
              style: TextStyle(
                color: color,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomerCard extends StatelessWidget {
  const _CustomerCard({
    required this.summary,
    required this.onTap,
  });

  final CustomerSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final user = summary.user;
    final initial =
        user.nama.trim().isNotEmpty ? user.nama.trim()[0].toUpperCase() : 'P';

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
              CircleAvatar(
                radius: 22,
                backgroundColor: colors.primaryContainer,
                child: Text(
                  initial,
                  style: TextStyle(
                    color: colors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          Icons.mail_outline_rounded,
                          size: 13.5,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            user.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: colors.secondaryContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${summary.totalOrders} pesanan',
                            style: TextStyle(
                              color: colors.onSecondaryContainer,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          summary.totalSpendFormatted,
                          style: TextStyle(
                            color: colors.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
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

class _CustomerDetailSheet extends StatelessWidget {
  const _CustomerDetailSheet({
    required this.summary,
    required this.onOpenOrder,
  });

  final CustomerSummary summary;
  final ValueChanged<OrderModel> onOpenOrder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final user = summary.user;
    final initial =
        user.nama.trim().isNotEmpty ? user.nama.trim()[0].toUpperCase() : 'P';

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              const SizedBox(height: 16),
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: colors.primary,
                    child: Text(
                      initial,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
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
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Bergabung: ${_formatDateOnly(user.createdAt)}',
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _MiniMetricCard(
                      label: 'Total Pesanan',
                      value: '${summary.totalOrders}',
                      color: const Color(0xFF1D4ED8),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MiniMetricCard(
                      label: 'Total Belanja',
                      value: summary.totalSpendFormatted,
                      color: colors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'Riwayat Pesanan',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              if (summary.orders.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Pelanggan ini belum memiliki riwayat pesanan.',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                )
              else
                for (final order in summary.orders) ...[
                  _RecentOrderTile(
                    order: order,
                    onTap: () => onOpenOrder(order),
                  ),
                  const SizedBox(height: 8),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Tab 4: Profil Admin
// -----------------------------------------------------------------------------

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

// -----------------------------------------------------------------------------
// Shared Feedback Widgets
// -----------------------------------------------------------------------------

class _ErrorStateView extends StatelessWidget {
  const _ErrorStateView({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, color: colors.error, size: 42),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurface, height: 1.4),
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
}

class _InlineWarningBanner extends StatelessWidget {
  const _InlineWarningBanner({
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: colors.error, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: colors.onErrorContainer,
                fontSize: 12,
              ),
            ),
          ),
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}

class _InlineInfoBanner extends StatelessWidget {
  const _InlineInfoBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: colors.onSecondaryContainer,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: colors.onSecondaryContainer,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
