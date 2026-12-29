import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/models/cart_item_model.dart';
import 'package:flutter_kelompok_keren/models/menu_model.dart';
import 'package:flutter_kelompok_keren/models/order_model.dart';
import 'package:flutter_kelompok_keren/models/user_model.dart';
import 'package:flutter_kelompok_keren/screens/customer/cart_tab.dart';
import 'package:flutter_kelompok_keren/screens/customer/order_history_tab.dart';
import 'package:flutter_kelompok_keren/services/cart_service.dart';
import 'package:flutter_kelompok_keren/services/order_service.dart';
import 'package:flutter_kelompok_keren/widgets/menu_card.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeOrderService implements OrderService {
  int createCalls = 0;

  @override
  Future<OrderModel> createOrder({
    required String userId,
    required List<CartItemModel> cartItems,
    String namaPemesan = '',
    String tipePesanan = OrderModel.tipeTakeAway,
    String nomorMeja = '',
    String catatan = '',
  }) async {
    createCalls++;
    final items = cartItems.map(OrderItemModel.fromCartItem).toList();
    return OrderModel(
      id: 'order-abc123',
      userId: userId,
      items: items,
      totalHarga: items.fold<double>(0, (acc, e) => acc + e.subtotal),
      totalPorsi: items.fold<int>(0, (acc, e) => acc + e.qty),
      status: OrderModel.statusMenunggu,
      namaPemesan: namaPemesan,
      tipePesanan: tipePesanan,
      nomorMeja: nomorMeja,
      catatan: catatan,
      createdAt: DateTime(2026, 12, 28, 18, 45),
    );
  }

  @override
  Stream<List<OrderModel>> watchUserOrders(String userId) =>
      const Stream<List<OrderModel>>.empty();

  @override
  Stream<List<OrderModel>> watchOrders() =>
      const Stream<List<OrderModel>>.empty();

  @override
  Future<void> updateOrderStatus({
    required String orderId,
    required String status,
  }) async {}
}

void main() {
  const sateAyam = MenuModel(
    id: 'm1',
    namaMenu: 'Sate Ayam',
    kategori: MenuModel.kategoriUtama,
    harga: 18000,
    deskripsi: 'Sate ayam bumbu kacang',
    isTersedia: true,
  );

  const esTeh = MenuModel(
    id: 'm2',
    namaMenu: 'Es Teh',
    kategori: MenuModel.kategoriMinuman,
    harga: 5000,
    deskripsi: 'Es teh manis',
    isTersedia: true,
  );

  const customer = UserModel(
    uid: 'user-1',
    nama: 'Budi',
    email: 'budi@example.com',
    role: UserModel.roleCustomer,
  );

  group('CartService', () {
    test('tambah, increment, decrement, hapus, dan totalHarga/totalPorsi', () {
      final cart = CartService();
      expect(cart.isEmpty, isTrue);

      cart.addItem(sateAyam);
      cart.addItem(esTeh);
      expect(cart.incrementQty('m1'), isTrue);
      expect(cart.totalPorsi, 3);
      expect(cart.totalHarga, 41000);

      expect(cart.decrementQty('m1'), isFalse);
      expect(cart.quantityFor('m1'), 1);

      expect(cart.decrementQty('m1'), isTrue);
      expect(cart.quantityFor('m1'), 0);

      expect(cart.removeItem('m2'), isTrue);
      expect(cart.isEmpty, isTrue);
    });
  });

  group('OrderModel', () {
    test('toCreateMap berisi field wajib dengan status menunggu', () {
      final order = OrderModel(
        id: 'o1',
        userId: 'user-1',
        items: [
          OrderItemModel.fromCartItem(const CartItemModel(menu: sateAyam, qty: 2)),
        ],
        totalHarga: 36000,
        totalPorsi: 2,
        status: OrderModel.statusMenunggu,
        namaPemesan: 'Budi',
        tipePesanan: OrderModel.tipeTakeAway,
      );

      final map = order.toCreateMap();
      expect(map['userId'], 'user-1');
      expect(map['totalHarga'], 36000);
      expect(map['totalPorsi'], 2);
      expect(map['status'], 'menunggu');
      expect(map['createdAt'], isA<FieldValue>());
      expect((map['items'] as List).length, 1);
    });

    test('fromMap kompatibel dengan dokumen minimal maupun legacy', () {
      final minimal = OrderModel.fromMap(
        id: 'min-1',
        data: {
          'userId': 'u1',
          'items': [
            {
              'menuId': 'm1',
              'namaMenu': 'Sate Ayam',
              'hargaSnapshot': 18000,
              'qty': 2,
              'subtotal': 36000,
            },
          ],
          'totalHarga': 36000,
          'totalPorsi': 2,
          'status': 'menunggu',
        },
      );
      expect(minimal.statusLabel, 'Menunggu');
      expect(minimal.totalPorsi, 2);
      expect(minimal.isMenunggu, isTrue);

      final legacy = OrderModel.fromMap(
        id: 'leg-1',
        data: {
          'userId': 'u1',
          'namaPemesan': 'Ani',
          'tipePesanan': 'Dine-in',
          'nomorMeja': 'Meja 2',
          'items': [
            {
              'menuId': 'm2',
              'namaMenu': 'Es Teh',
              'hargaSnapshot': 5000,
              'qty': 3,
              'subtotal': 15000,
            },
          ],
          'totalHarga': 15000,
          'status': 'Diproses',
        },
      );
      expect(legacy.statusLabel, 'Diproses');
      expect(legacy.totalPorsi, 3);
      expect(legacy.isDiproses, isTrue);
    });

    test('compareNewestFirst mengurutkan terbaru di atas', () {
      final pending = OrderModel(
        id: 'p',
        userId: 'u',
        items: const [],
        totalHarga: 10000,
        totalPorsi: 1,
        status: 'menunggu',
      );
      final older = pending.copyWith(id: 'a', createdAt: DateTime(2026, 12, 27));
      final newer = pending.copyWith(id: 'b', createdAt: DateTime(2026, 12, 28));

      final list = [older, newer, pending]..sort(OrderModel.compareNewestFirst);
      expect(list.map((e) => e.id).toList(), ['p', 'b', 'a']);
    });
  });

  group('UI Keranjang & Pesanan Saya', () {
    testWidgets('Keranjang memakai MenuThumbnail dan bebas teks Fitur 3', (
      tester,
    ) async {
      final cart = CartService()..addItem(sateAyam);
      var orderCreatedCalled = false;

      // Jangan instansiasi live FirebaseFirestore.instance.
      final fakeOrderService = _FakeOrderService();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomerCartTab(
              user: customer,
              cartService: cart,
              orderService: fakeOrderService,
              onBrowseMenu: () {},
              onOrderCreated: () => orderCreatedCalled = true,
            ),
          ),
        ),
      );

      expect(find.byType(MenuThumbnail), findsOneWidget);
      expect(find.textContaining('Fitur 3'), findsNothing);
      expect(find.text('Checkout'), findsOneWidget);
      expect(find.text('Rp 18.000'), findsWidgets);

      await tester.tap(find.byTooltip('Tambah jumlah'));
      await tester.pump();
      expect(cart.totalPorsi, 2);
      expect(cart.totalHarga, 36000);

      await tester.tap(find.text('Checkout'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Konfirmasi Pesanan'));
      await tester.pumpAndSettle();

      expect(fakeOrderService.createCalls, 1);
      expect(cart.isEmpty, isTrue);
      expect(orderCreatedCalled, isTrue);
      expect(find.textContaining('berhasil dibuat'), findsOneWidget);
    });

    testWidgets('Pesanan Saya menampilkan item, total, status, bebas Fitur 4A', (
      tester,
    ) async {
      final order = OrderModel(
        id: 'abc12345',
        userId: 'user-1',
        items: [
          OrderItemModel.fromCartItem(const CartItemModel(menu: sateAyam, qty: 2)),
          OrderItemModel.fromCartItem(const CartItemModel(menu: esTeh, qty: 1)),
        ],
        totalHarga: 41000,
        totalPorsi: 3,
        status: OrderModel.statusMenunggu,
        createdAt: DateTime(2026, 12, 28, 18, 45),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomerOrderHistoryTab(
              orders: [order],
              isLoading: false,
              errorMessage: null,
              onRetry: () {},
              onBrowseMenu: () {},
            ),
          ),
        ),
      );

      expect(find.textContaining('Fitur 4A'), findsNothing);
      expect(find.text('Pesanan #ABC123'), findsOneWidget);
      expect(find.text('Sate Ayam'), findsOneWidget);
      expect(find.text('Es Teh'), findsOneWidget);
      expect(find.text('Rp 41.000'), findsOneWidget);
      expect(find.text('Menunggu'), findsWidgets);
    });
  });
}
