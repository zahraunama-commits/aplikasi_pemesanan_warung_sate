import 'package:flutter_kelompok_keren/models/admin_analytics.dart';
import 'package:flutter_kelompok_keren/models/order_model.dart';
import 'package:flutter_kelompok_keren/models/user_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sampleAdmin = UserModel(
    uid: 'admin-1',
    nama: 'Admin Annie',
    email: 'admin@warungannie.com',
    role: UserModel.roleAdmin,
    createdAt: DateTime(2026, 12, 1, 9),
  );

  final sampleAndi = UserModel(
    uid: 'cust-1',
    nama: 'Andi Pratama',
    email: 'andi@email.com',
    role: UserModel.roleCustomer,
    createdAt: DateTime(2026, 12, 18, 10),
  );

  final sampleSiti = UserModel(
    uid: 'cust-2',
    nama: 'Siti Rahmawati',
    email: 'siti@email.com',
    role: UserModel.roleCustomer,
    createdAt: DateTime(2026, 12, 20, 11),
  );

  OrderModel makeOrder({
    required String id,
    required String userId,
    required String status,
    required double totalHarga,
    required DateTime createdAt,
  }) {
    return OrderModel(
      id: id,
      userId: userId,
      namaPemesan: userId == 'cust-1' ? 'Andi Pratama' : 'Siti Rahmawati',
      nomorMeja: '01',
      tipePesanan: 'Dine-in',
      items: [
        OrderItemModel(
          menuId: 'm1',
          namaMenu: 'Sate Ayam',
          hargaSnapshot: totalHarga,
          qty: 1,
          subtotal: totalHarga,
        ),
      ],
      totalHarga: totalHarga,
      catatan: '',
      status: status,
      createdAt: createdAt,
    );
  }

  group('OrderModel status & filter', () {
    test('matchesFilter memetakan tab Pending ke Menunggu', () {
      final menunggu = makeOrder(
        id: 'o1',
        userId: 'cust-1',
        status: OrderModel.statusMenunggu,
        totalHarga: 18000,
        createdAt: DateTime(2026, 12, 24, 12),
      );
      final diproses = makeOrder(
        id: 'o2',
        userId: 'cust-1',
        status: OrderModel.statusDiproses,
        totalHarga: 25000,
        createdAt: DateTime(2026, 12, 24, 11),
      );
      final diantarLegacy = makeOrder(
        id: 'o3',
        userId: 'cust-2',
        status: 'Diantar',
        totalHarga: 20000,
        createdAt: DateTime(2026, 12, 24, 10),
      );

      expect(menunggu.matchesFilter(OrderModel.filterPending), isTrue);
      expect(menunggu.matchesFilter(OrderModel.filterSemua), isTrue);
      expect(menunggu.matchesFilter(OrderModel.filterDiproses), isFalse);
      expect(diproses.matchesFilter(OrderModel.filterDiproses), isTrue);
      expect(diantarLegacy.matchesFilter(OrderModel.filterDiantar), isTrue);
      expect(menunggu.nextAllowedStatus, OrderModel.statusDiproses);
      expect(diproses.nextAllowedStatus, OrderModel.statusSelesai);
    });

    test('isWritableStatus hanya mengizinkan status sesuai firestore.rules', () {
      expect(OrderModel.isWritableStatus('Menunggu'), isTrue);
      expect(OrderModel.isWritableStatus('Diproses'), isTrue);
      expect(OrderModel.isWritableStatus('Selesai'), isTrue);
      expect(OrderModel.isWritableStatus('Dibatalkan'), isTrue);
      expect(OrderModel.isWritableStatus('Pending'), isFalse);
      expect(OrderModel.isWritableStatus('Diantar'), isFalse);
    });
  });

  group('AdminDashboardStats', () {
    test('menghitung pendapatan hari ini, pesanan, pelanggan, dan menunggu', () {
      // Kamis, 24 Des 2026
      final now = DateTime(2026, 12, 24, 15);
      final orders = [
        makeOrder(
          id: 'o1',
          userId: 'cust-1',
          status: 'Menunggu',
          totalHarga: 46000,
          createdAt: DateTime(2026, 12, 24, 14),
        ),
        makeOrder(
          id: 'o2',
          userId: 'cust-2',
          status: 'Selesai',
          totalHarga: 50000,
          createdAt: DateTime(2026, 12, 24, 10),
        ),
        // Dibatalkan hari ini tidak masuk pendapatan
        makeOrder(
          id: 'o3',
          userId: 'cust-2',
          status: 'Dibatalkan',
          totalHarga: 10000,
          createdAt: DateTime(2026, 12, 24, 9),
        ),
        // Selasa minggu yang sama (22 Des 2026)
        makeOrder(
          id: 'o4',
          userId: 'cust-1',
          status: 'Selesai',
          totalHarga: 57000,
          createdAt: DateTime(2026, 12, 22, 12),
        ),
      ];

      final stats = AdminDashboardStats.compute(
        orders: orders,
        users: [sampleAdmin, sampleAndi, sampleSiti],
        now: now,
      );

      expect(stats.pendapatanHariIni, 96000);
      expect(stats.totalPesanan, 4);
      expect(stats.pesananHariIni, 3);
      expect(stats.totalPelanggan, 2);
      expect(stats.pesananMenunggu, 1);
      expect(stats.totalPendapatanMingguan, 153000);
      expect(stats.weeklySales.length, 7);
      // Selasa = index 1, Kamis = index 3
      expect(stats.weeklySales[1].revenue, 57000);
      expect(stats.weeklySales[3].revenue, 96000);
      expect(stats.weeklySales[3].isToday, isTrue);
      expect(stats.recentOrders.first.id, 'o1');
    });
  });

  group('CustomerSummary', () {
    test('mengecualikan admin, menjumlah belanja non-batal, dan filter pencarian', () {
      final orders = [
        makeOrder(
          id: 'o1',
          userId: 'cust-1',
          status: 'Menunggu',
          totalHarga: 46000,
          createdAt: DateTime(2026, 12, 24, 14),
        ),
        makeOrder(
          id: 'o2',
          userId: 'cust-1',
          status: 'Selesai',
          totalHarga: 57000,
          createdAt: DateTime(2026, 12, 22, 12),
        ),
        makeOrder(
          id: 'o3',
          userId: 'cust-2',
          status: 'Dibatalkan',
          totalHarga: 10000,
          createdAt: DateTime(2026, 12, 21, 9),
        ),
      ];

      final list = CustomerSummary.buildList(
        users: [sampleAdmin, sampleSiti, sampleAndi],
        orders: orders,
      );

      expect(list.length, 2);
      expect(list.first.user.uid, 'cust-1');
      expect(list.first.totalOrders, 2);
      expect(list.first.totalSpend, 103000);
      expect(list.last.user.uid, 'cust-2');
      expect(list.last.totalOrders, 1);
      expect(list.last.totalSpend, 0);
      expect(list.first.matchesQuery('andi'), isTrue);
      expect(list.first.matchesQuery('siti'), isFalse);
      expect(list.last.matchesQuery('siti@email.com'), isTrue);
    });
  });
}
