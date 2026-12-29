import 'package:flutter_kelompok_keren/models/menu_model.dart';
import 'package:flutter_kelompok_keren/models/order_model.dart';
import 'package:flutter_kelompok_keren/models/user_model.dart';

/// Satu titik data penjualan harian (Senin–Minggu) untuk grafik Dasbor Admin.
class DailySalesPoint {
  const DailySalesPoint({
    required this.dayLabel,
    required this.date,
    required this.revenue,
    required this.orderCount,
    required this.isToday,
  });

  final String dayLabel;
  final DateTime date;
  final double revenue;
  final int orderCount;
  final bool isToday;
}

/// Ringkasan statistik real-time untuk Dasbor Admin.
class AdminDashboardStats {
  const AdminDashboardStats({
    required this.pendapatanHariIni,
    required this.totalPesanan,
    required this.pesananHariIni,
    required this.totalPelanggan,
    required this.pesananMenunggu,
    required this.weeklySales,
    required this.totalPendapatanMingguan,
    required this.recentOrders,
  });

  static const List<String> _dayLabels = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  final double pendapatanHariIni;
  final int totalPesanan;
  final int pesananHariIni;
  final int totalPelanggan;
  final int pesananMenunggu;
  final List<DailySalesPoint> weeklySales;
  final double totalPendapatanMingguan;
  final List<OrderModel> recentOrders;

  String get pendapatanHariIniFormatted =>
      MenuModel.formatRupiah(pendapatanHariIni);

  String get totalPendapatanMingguanFormatted =>
      MenuModel.formatRupiah(totalPendapatanMingguan);

  static bool isSameCalendarDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Menghitung seluruh metrik dasbor dari daftar pesanan dan pengguna.
  factory AdminDashboardStats.compute({
    required List<OrderModel> orders,
    required List<UserModel> users,
    DateTime? now,
    int recentLimit = 5,
  }) {
    final reference = now ?? DateTime.now();
    final today = DateTime(reference.year, reference.month, reference.day);
    // Senin sebagai hari pertama minggu berjalan (weekday: 1 = Sen .. 7 = Min).
    final startOfWeek = today.subtract(Duration(days: today.weekday - 1));

    var pendapatanHariIni = 0.0;
    var pesananHariIni = 0;
    var pesananMenunggu = 0;
    var totalPendapatanMingguan = 0.0;

    final revenueByDay = List<double>.filled(7, 0);
    final countByDay = List<int>.filled(7, 0);

    for (final order in orders) {
      if (order.isPending) {
        pesananMenunggu++;
      }

      final createdAt = order.createdAt;
      if (createdAt == null) continue;

      final localCreated = createdAt.toLocal();
      final orderDate = DateTime(
        localCreated.year,
        localCreated.month,
        localCreated.day,
      );

      if (isSameCalendarDay(orderDate, today)) {
        pesananHariIni++;
        if (order.countsAsRevenue) {
          pendapatanHariIni += order.totalHarga;
        }
      }

      final dayDiff = orderDate.difference(startOfWeek).inDays;
      if (dayDiff >= 0 && dayDiff < 7) {
        countByDay[dayDiff]++;
        if (order.countsAsRevenue) {
          revenueByDay[dayDiff] += order.totalHarga;
          totalPendapatanMingguan += order.totalHarga;
        }
      }
    }

    final weeklySales = List<DailySalesPoint>.generate(7, (index) {
      final date = startOfWeek.add(Duration(days: index));
      return DailySalesPoint(
        dayLabel: _dayLabels[index],
        date: date,
        revenue: revenueByDay[index],
        orderCount: countByDay[index],
        isToday: isSameCalendarDay(date, today),
      );
    });

    final totalPelanggan = users.where((user) => user.isCustomer).length;

    final sortedOrders = List<OrderModel>.from(orders)
      ..sort(OrderModel.compareNewestFirst);

    return AdminDashboardStats(
      pendapatanHariIni: pendapatanHariIni,
      totalPesanan: orders.length,
      pesananHariIni: pesananHariIni,
      totalPelanggan: totalPelanggan,
      pesananMenunggu: pesananMenunggu,
      weeklySales: weeklySales,
      totalPendapatanMingguan: totalPendapatanMingguan,
      recentOrders: sortedOrders.take(recentLimit).toList(),
    );
  }
}

/// Ringkasan agregat satu pelanggan dari gabungan `users` dan `orders`.
class CustomerSummary {
  const CustomerSummary({
    required this.user,
    required this.orders,
    required this.totalOrders,
    required this.totalSpend,
    this.lastOrderAt,
  });

  final UserModel user;
  final List<OrderModel> orders;
  final int totalOrders;
  final double totalSpend;
  final DateTime? lastOrderAt;

  String get totalSpendFormatted => MenuModel.formatRupiah(totalSpend);

  bool matchesQuery(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return true;
    return user.nama.toLowerCase().contains(normalized) ||
        user.email.toLowerCase().contains(normalized);
  }

  /// Membangun daftar ringkasan pelanggan (hanya `role == 'customer'`),
  /// diurutkan dari total belanja terbesar, jumlah pesanan, lalu nama.
  static List<CustomerSummary> buildList({
    required List<UserModel> users,
    required List<OrderModel> orders,
  }) {
    final ordersByUser = <String, List<OrderModel>>{};
    for (final order in orders) {
      ordersByUser.putIfAbsent(order.userId, () => <OrderModel>[]).add(order);
    }

    final summaries = <CustomerSummary>[];
    for (final user in users) {
      if (!user.isCustomer) continue;
      final userOrders = List<OrderModel>.from(
        ordersByUser[user.uid] ?? const <OrderModel>[],
      )..sort(OrderModel.compareNewestFirst);

      var totalSpend = 0.0;
      DateTime? lastOrderAt;
      for (final order in userOrders) {
        if (order.countsAsRevenue) {
          totalSpend += order.totalHarga;
        }
        final createdAt = order.createdAt;
        if (createdAt != null &&
            (lastOrderAt == null || createdAt.isAfter(lastOrderAt))) {
          lastOrderAt = createdAt;
        }
      }

      summaries.add(
        CustomerSummary(
          user: user,
          orders: userOrders,
          totalOrders: userOrders.length,
          totalSpend: totalSpend,
          lastOrderAt: lastOrderAt,
        ),
      );
    }

    summaries.sort((a, b) {
      final spendCompare = b.totalSpend.compareTo(a.totalSpend);
      if (spendCompare != 0) return spendCompare;

      final countCompare = b.totalOrders.compareTo(a.totalOrders);
      if (countCompare != 0) return countCompare;

      return a.user.nama.toLowerCase().compareTo(b.user.nama.toLowerCase());
    });

    return summaries;
  }
}
