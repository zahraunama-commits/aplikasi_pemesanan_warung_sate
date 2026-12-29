import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/models/menu_model.dart';
import 'package:flutter_kelompok_keren/models/user_model.dart';
import 'package:flutter_kelompok_keren/screens/admin/admin_home_page.dart';
import 'package:flutter_kelompok_keren/services/menu_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCrudMenuService implements MenuService {
  _FakeCrudMenuService(List<MenuModel> initial) : _menus = List.of(initial) {
    _controller.add(List.of(_menus));
  }

  final _controller = StreamController<List<MenuModel>>.broadcast();
  final List<MenuModel> _menus;

  int createCalls = 0;
  int updateCalls = 0;
  int toggleCalls = 0;
  int deleteCalls = 0;
  String? lastCreatedName;
  bool? lastCreatedPopular;
  String? lastDeletedId;
  bool? lastToggleValue;

  void emitCurrent() => _controller.add(List.of(_menus));

  @override
  Stream<List<MenuModel>> watchMenus() => _controller.stream;

  @override
  Stream<List<MenuModel>> watchPopularMenus() =>
      watchMenus().map((m) => m.where((e) => e.isPopular).toList());

  @override
  Stream<List<MenuModel>> watchRecommendedMenus() =>
      watchMenus().map((m) => m.where((e) => e.isRecommended).toList());

  @override
  Future<void> createMenu({
    required String name,
    required double price,
    required String category,
    required String description,
    String imageUrl = '',
    bool isAvailable = true,
    bool isPopular = false,
    bool isRecommended = false,
    double rating = 0.0,
    int reviewCount = 0,
  }) async {
    createCalls++;
    lastCreatedName = name;
    lastCreatedPopular = isPopular;
    _menus.add(
      MenuModel(
        id: 'new-${_menus.length + 1}',
        namaMenu: name.trim(),
        kategori: category,
        harga: price,
        deskripsi: description.trim(),
        isTersedia: isAvailable,
        isPopular: isPopular,
        isRecommended: isRecommended,
        rating: rating,
        reviewCount: reviewCount,
        imageUrl: imageUrl.trim(),
      ),
    );
    emitCurrent();
  }

  @override
  Future<void> updateMenu({
    required String menuId,
    required String name,
    required double price,
    required String category,
    required String description,
    required String imageUrl,
    required bool isAvailable,
    required bool isPopular,
    required bool isRecommended,
    double rating = 0.0,
    int reviewCount = 0,
  }) async {
    updateCalls++;
    final index = _menus.indexWhere((m) => m.id == menuId);
    if (index != -1) {
      _menus[index] = MenuModel(
        id: menuId,
        namaMenu: name.trim(),
        kategori: category,
        harga: price,
        deskripsi: description.trim(),
        isTersedia: isAvailable,
        isPopular: isPopular,
        isRecommended: isRecommended,
        rating: rating,
        reviewCount: reviewCount,
        imageUrl: imageUrl.trim(),
      );
      emitCurrent();
    }
  }

  @override
  Future<void> toggleMenuAvailability({
    required MenuModel menu,
    required bool isAvailable,
  }) async {
    toggleCalls++;
    lastToggleValue = isAvailable;
    await updateMenu(
      menuId: menu.id,
      name: menu.namaMenu,
      price: menu.harga,
      category: menu.kategori,
      description: menu.deskripsi,
      imageUrl: menu.imageUrl,
      isAvailable: isAvailable,
      isPopular: menu.isPopular,
      isRecommended: menu.isRecommended,
      rating: menu.rating,
      reviewCount: menu.reviewCount,
    );
  }

  @override
  Future<void> deleteMenu(String menuId) async {
    deleteCalls++;
    lastDeletedId = menuId;
    _menus.removeWhere((m) => m.id == menuId);
    emitCurrent();
  }

  Future<void> dispose() => _controller.close();
}

void main() {
  const adminUser = UserModel(
    uid: 'admin-1',
    nama: 'Admin Annie',
    email: 'admin@warungannie.com',
    role: UserModel.roleAdmin,
  );

  const sampleMenu = MenuModel(
    id: 'm1',
    namaMenu: 'Sate Ayam Annie',
    kategori: 'Utama',
    harga: 28000,
    deskripsi: 'Bumbu kacang khas.',
    isTersedia: true,
    isPopular: true,
    isRecommended: true,
    rating: 4.9,
    reviewCount: 120,
  );

  testWidgets('Admin Kelola Menu mendukung tambah, edit, toggle stok, dan hapus',
      (tester) async {
    tester.view.physicalSize = const Size(430, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final service = _FakeCrudMenuService([sampleMenu]);
    addTearDown(service.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: AdminHomePage(
          user: adminUser,
          isSigningOut: false,
          onSignOut: () {},
          menuService: service,
          ordersStream: const Stream<QuerySnapshot<Map<String, dynamic>>>.empty(),
        ),
      ),
    );
    await tester.pump();
    // Emit ulang karena broadcast stream tidak menyimpan event sebelum subscribe.
    service.emitCurrent();
    await tester.pumpAndSettle();

    // Pindah ke tab Menu (index 1).
    await tester.tap(find.text('Menu'));
    await tester.pumpAndSettle();

    // Banner kuning Fitur 4B sudah tidak ada.
    expect(find.textContaining('tahap Fitur 4B'), findsNothing);
    expect(find.text('Sate Ayam Annie'), findsOneWidget);

    // 1. Toggle stok via badge Tersedia (bukan chip filter di atas).
    await tester.tap(find.text('Tersedia').last);
    await tester.pumpAndSettle();
    expect(service.toggleCalls, 1);
    expect(service.lastToggleValue, isFalse);
    expect(find.text('Stok Habis'), findsOneWidget);

    // 2. Tambah Menu via FAB.
    await tester.tap(find.text('Tambah Menu'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Menu'),
      'Gule Kambing',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Harga (Rp)'),
      '35000',
    );
    await tester.tap(find.widgetWithText(SwitchListTile, 'Menu Populer'));
    await tester.ensureVisible(find.text('Simpan Menu'));
    await tester.tap(find.text('Simpan Menu'));
    await tester.pumpAndSettle();

    expect(service.createCalls, 1);
    expect(service.lastCreatedName, 'Gule Kambing');
    expect(service.lastCreatedPopular, isTrue);
    expect(find.text('Gule Kambing'), findsOneWidget);

    // 3. Edit Menu.
    await tester.tap(find.byTooltip('Edit Menu').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Menu'),
      'Sate Ayam Spesial',
    );
    await tester.ensureVisible(find.text('Simpan Perubahan'));
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    expect(service.updateCalls, 2); // 1 dari toggle + 1 dari edit
    expect(find.text('Sate Ayam Spesial'), findsOneWidget);

    // 4. Hapus Menu dengan dialog konfirmasi.
    await tester.tap(find.byTooltip('Hapus Menu').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Yakin ingin menghapus menu ini?'), findsOneWidget);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(service.deleteCalls, 1);
    expect(service.lastDeletedId, 'm1');
    expect(find.text('Sate Ayam Spesial'), findsNothing);
  });

  testWidgets(
      '4 kartu statistik Dasbor interaktif & menampilkan jumlah pesanan live',
      (tester) async {
    tester.view.physicalSize = const Size(430, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final unavailableMenu = const MenuModel(
      id: 'm2',
      namaMenu: 'Sate Kambing',
      kategori: 'Utama',
      harga: 42000,
      deskripsi: 'Sedang habis.',
      isTersedia: false,
    );

    final service = _FakeCrudMenuService([sampleMenu, unavailableMenu]);
    addTearDown(service.dispose);

    final fakeSnapshot = _FakeQuerySnapshot([
      _FakeQueryDocumentSnapshot('o1', {
        'userId': 'u1',
        'namaPemesan': 'Andi',
        'status': 'Menunggu',
        'totalHarga': 28000,
        'totalPorsi': 1,
        'items': [
          {
            'menuId': 'm1',
            'namaMenu': 'Sate Ayam Annie',
            'hargaSnapshot': 28000,
            'qty': 1,
            'subtotal': 28000,
          },
        ],
      }),
      _FakeQueryDocumentSnapshot('o2', {
        'userId': 'u2',
        'namaPemesan': 'Budi',
        'status': 'Menunggu',
        'totalHarga': 28000,
        'totalPorsi': 1,
        'items': [
          {
            'menuId': 'm1',
            'namaMenu': 'Sate Ayam Annie',
            'hargaSnapshot': 28000,
            'qty': 1,
            'subtotal': 28000,
          },
        ],
      }),
      _FakeQueryDocumentSnapshot('o3', {
        'userId': 'u3',
        'namaPemesan': 'Citra',
        'status': 'Diproses',
        'totalHarga': 42000,
        'totalPorsi': 1,
        'items': [
          {
            'menuId': 'm2',
            'namaMenu': 'Sate Kambing',
            'hargaSnapshot': 42000,
            'qty': 1,
            'subtotal': 42000,
          },
        ],
      }),
    ]);

    final ordersController =
        StreamController<QuerySnapshot<Map<String, dynamic>>>();
    addTearDown(ordersController.close);

    await tester.pumpWidget(
      MaterialApp(
        home: AdminHomePage(
          user: adminUser,
          isSigningOut: false,
          onSignOut: () {},
          menuService: service,
          ordersStream: ordersController.stream,
        ),
      ),
    );
    await tester.pump();
    service.emitCurrent();
    ordersController.add(fakeSnapshot);
    await tester.pumpAndSettle();

    // Badge live tampil pada Total Menu, Menunggu, Diproses, dan grafik penjualan.
    expect(find.text('live'), findsNWidgets(4));
    expect(find.text('Fitur 4B'), findsNothing);
    expect(find.text('Belum ada data penjualan'), findsOneWidget);
    expect(find.text('2'), findsNWidgets(2)); // Total Menu = 2 & Menunggu = 2
    expect(find.text('1'), findsNWidgets(2)); // Menu Tersedia = 1 & Diproses = 1

    // Tap Menu Tersedia -> tab Menu dengan filter Tersedia aktif.
    await tester.tap(find.text('Menu Tersedia'));
    await tester.pumpAndSettle();
    expect(find.text('Kelola Menu'), findsOneWidget);
    expect(find.text('Sate Ayam Annie'), findsOneWidget);
    expect(find.text('Sate Kambing'), findsNothing);

    // Kembali ke Dasbor, tap Total Menu -> tab Menu menampilkan semua.
    await tester.tap(find.text('Dasbor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Total Menu'));
    await tester.pumpAndSettle();
    expect(find.text('Kelola Menu'), findsOneWidget);
    expect(find.text('Sate Ayam Annie'), findsOneWidget);
    expect(find.text('Sate Kambing'), findsOneWidget);

    // Kembali ke Dasbor, tap Menunggu -> tab Pesanan dengan filter Menunggu.
    await tester.tap(find.text('Dasbor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Menunggu'));
    await tester.pumpAndSettle();
    expect(find.text('Kelola Pesanan'), findsOneWidget);
    expect(find.text('Andi'), findsOneWidget);
    expect(find.text('Budi'), findsOneWidget);
    expect(find.text('Citra'), findsNothing);

    // Kembali ke Dasbor, tap Diproses -> tab Pesanan dengan filter Diproses.
    await tester.tap(find.text('Dasbor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Diproses'));
    await tester.pumpAndSettle();
    expect(find.text('Kelola Pesanan'), findsOneWidget);
    expect(find.text('Citra'), findsOneWidget);
    expect(find.text('Andi'), findsNothing);
  });

  testWidgets(
      'Dasbor menampilkan angka 0 saat kosong dan grafik penjualan live dari pesanan Selesai',
      (tester) async {
    tester.view.physicalSize = const Size(430, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final service = _FakeCrudMenuService([]);
    addTearDown(service.dispose);

    final ordersController =
        StreamController<QuerySnapshot<Map<String, dynamic>>>();
    addTearDown(ordersController.close);

    await tester.pumpWidget(
      MaterialApp(
        home: AdminHomePage(
          user: adminUser,
          isSigningOut: false,
          onSignOut: () {},
          menuService: service,
          ordersStream: ordersController.stream,
        ),
      ),
    );
    await tester.pump();
    service.emitCurrent();
    ordersController.add(_FakeQuerySnapshot([]));
    await tester.pumpAndSettle();

    // Semua kartu statistik menampilkan 0 (bukan tanda strip).
    expect(find.text('0'), findsNWidgets(4));
    expect(find.text('—'), findsNothing);
    expect(find.text('Belum ada data penjualan'), findsOneWidget);

    // Emit pesanan Selesai hari ini -> grafik Penjualan Mingguan ter-update.
    final now = DateTime.now();
    ordersController.add(
      _FakeQuerySnapshot([
        _FakeQueryDocumentSnapshot('done-1', {
          'userId': 'u1',
          'namaPemesan': 'Dewi',
          'status': 'Selesai',
          'totalHarga': 56000,
          'totalPorsi': 2,
          'createdAt': Timestamp.fromDate(now),
          'items': [
            {
              'menuId': 'm1',
              'namaMenu': 'Sate Ayam Annie',
              'hargaSnapshot': 28000,
              'qty': 2,
              'subtotal': 56000,
            },
          ],
        }),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada data penjualan'), findsNothing);
    expect(find.text('Rp 56.000 • 1 pesanan selesai'), findsOneWidget);
  });
}

class _FakeQuerySnapshot
    implements QuerySnapshot<Map<String, dynamic>> {
  _FakeQuerySnapshot(this.docs);

  @override
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class
class _FakeQueryDocumentSnapshot
    implements QueryDocumentSnapshot<Map<String, dynamic>> {
  _FakeQueryDocumentSnapshot(this.id, this._data);

  @override
  final String id;

  final Map<String, dynamic> _data;

  @override
  Map<String, dynamic> data() => _data;

  @override
  bool get exists => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
