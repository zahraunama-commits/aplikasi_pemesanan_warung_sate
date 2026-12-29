import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/models/menu_model.dart';
import 'package:flutter_kelompok_keren/screens/customer/customer_beranda_tab.dart';
import 'package:flutter_kelompok_keren/screens/customer/menu_catalog_tab.dart';
import 'package:flutter_kelompok_keren/services/cart_service.dart';
import 'package:flutter_kelompok_keren/services/menu_service.dart';
import 'package:flutter_kelompok_keren/widgets/menu_card.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeMenuService implements MenuService {
  _FakeMenuService(this._streamFactory);

  final Stream<List<MenuModel>> Function() _streamFactory;
  int watchCalls = 0;

  @override
  Stream<List<MenuModel>> watchMenus() {
    watchCalls++;
    return _streamFactory();
  }

  @override
  Stream<List<MenuModel>> watchPopularMenus() {
    return watchMenus().map(
      (menus) => menus.where((m) => m.isPopular).toList(),
    );
  }

  @override
  Stream<List<MenuModel>> watchRecommendedMenus() {
    return watchMenus().map(
      (menus) => menus.where((m) => m.isRecommended).toList(),
    );
  }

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
  }) async {}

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
  }) async {}

  @override
  Future<void> toggleMenuAvailability({
    required MenuModel menu,
    required bool isAvailable,
  }) async {}

  @override
  Future<void> deleteMenu(String menuId) async {}
}

void main() {
  final sampleMenus = <MenuModel>[
    const MenuModel(
      id: 'm1',
      namaMenu: 'Sate Ayam Annie',
      kategori: 'Utama',
      harga: 28000,
      deskripsi: '10 tusuk sate ayam bumbu kacang khas.',
      isTersedia: true,
      isPopular: true,
      isRecommended: true,
      rating: 4.9,
      reviewCount: 245,
      imageUrl: '',
    ),
    const MenuModel(
      id: 'm2',
      namaMenu: 'Sate Kambing',
      kategori: 'Utama',
      harga: 42000,
      deskripsi: 'Sate kambing empuk bumbu kecap.',
      isTersedia: true,
      isPopular: true,
      isRecommended: false,
      rating: 4.8,
      reviewCount: 186,
      imageUrl: '',
    ),
    const MenuModel(
      id: 'm3',
      namaMenu: 'Lontong',
      kategori: 'Pendamping',
      harga: 7000,
      deskripsi: 'Lontong lembut pendamping sate.',
      isTersedia: true,
      isPopular: false,
      isRecommended: true,
      rating: 4.7,
      reviewCount: 98,
      imageUrl: '',
    ),
    const MenuModel(
      id: 'm4',
      namaMenu: 'Es Teh Manis',
      kategori: 'Minuman',
      harga: 5000,
      deskripsi: 'Es teh manis segar.',
      isTersedia: false,
      isPopular: false,
      isRecommended: false,
      rating: 4.7,
      reviewCount: 310,
      imageUrl: '',
    ),
  ];

  group('MenuModel parsing & helper', () {
    test('parses new English schema fields accurately', () {
      final menu = MenuModel.fromMap(
        id: 'doc-1',
        data: {
          'name': 'Sate Ayam Annie',
          'description': 'Bumbu kacang khas Warung Sate Ayam Annie.',
          'price': 28000,
          'category': 'Utama',
          'isPopular': true,
          'isRecommended': true,
          'rating': 4.9,
          'reviewCount': 245,
          'isAvailable': true,
          'imageUrl': 'https://example.com/sate.jpg',
        },
      );

      expect(menu.name, 'Sate Ayam Annie');
      expect(menu.namaMenu, 'Sate Ayam Annie');
      expect(menu.price, 28000);
      expect(menu.hargaFormatted, 'Rp 28.000');
      expect(menu.category, 'Utama');
      expect(menu.isPopular, isTrue);
      expect(menu.isRecommended, isTrue);
      expect(menu.rating, 4.9);
      expect(menu.reviewCount, 245);
      expect(menu.isAvailable, isTrue);
      expect(menu.hasValidImageUrl, isTrue);
    });

    test('parses legacy Indonesian schema fields with safe defaults', () {
      final menu = MenuModel.fromMap(
        id: 'legacy-1',
        data: {
          'namaMenu': 'Es Teh Manis',
          'deskripsi': 'Segar dingin.',
          'harga': 5000,
          'kategori': 'Minuman',
          'isTersedia': true,
        },
      );

      expect(menu.name, 'Es Teh Manis');
      expect(menu.hargaFormatted, 'Rp 5.000');
      expect(menu.isPopular, isFalse);
      expect(menu.isRecommended, isFalse);
      expect(menu.rating, 0.0);
      expect(menu.reviewCount, 0);
      expect(menu.hasValidImageUrl, isFalse);
      expect(menu.localAssetPath, 'assets/images/es_teh.jpg');
    });

    test('tolerates string price, string updatedAt, and missing flags', () {
      final menu = MenuModel.fromMap(
        id: 'tolerant-1',
        data: {
          'namaMenu': 'Sate Ayam',
          'kategori': 'Utama',
          'harga': 'Rp 28.000',
          'isPopular': 'true',
          'isRecommended': 'false',
          'updatedAt': '2026-12-19T07:45:00Z',
        },
      );

      expect(menu.name, 'Sate Ayam');
      expect(menu.price, 28000);
      expect(menu.isAvailable, isTrue);
      expect(menu.isPopular, isTrue);
      expect(menu.isRecommended, isFalse);
      expect(menu.updatedAt, isNotNull);
      expect(menu.localAssetPath, 'assets/images/sate_ayam.jpg');
    });

    test(
        'does not drop es-kosong / sate-ayam on shadowed empty keys, casing, '
        'trailing spaces, or formatted prices', () {
      final sateAyam = MenuModel.fromMap(
        id: 'sate-ayam',
        data: {
          'name': '',
          'namaMenu ': 'Sate Ayam',
          'price': 0,
          'harga': '18.000,00',
          'category': 'Utama',
          'isAvailable': true,
          'imageUrl': '',
        },
      );
      expect(sateAyam.namaMenu, 'Sate Ayam');
      expect(sateAyam.harga, 18000);
      expect(sateAyam.isAvailable, isTrue);
      expect(sateAyam.localAssetPath, 'assets/images/sate_ayam.jpg');

      final esKosong = MenuModel.fromMap(
        id: 'es-kosong',
        data: {
          'nama_menu': 'Es Kosong',
          'harga_menu': '3,000',
          'kategori': 'Minuman',
          'is_available': true,
          'imageUrl': '',
        },
      );
      expect(esKosong.namaMenu, 'Es Kosong');
      expect(esKosong.harga, 3000);
      expect(esKosong.isAvailable, isTrue);
      expect(esKosong.localAssetPath, 'assets/images/es_kosong.jpg');
    });

    test('matchesFilter searches name, description, and category', () {
      final menu = sampleMenus.first;
      expect(
        menu.matchesFilter(selectedCategory: 'Semua', query: 'annie'),
        isTrue,
      );
      expect(
        menu.matchesFilter(selectedCategory: 'Semua', query: 'kacang'),
        isTrue,
      );
      expect(
        menu.matchesFilter(selectedCategory: 'Minuman', query: ''),
        isFalse,
      );
    });
  });

  group('CustomerBerandaTab', () {
    testWidgets('shows error state and reloads on Muat Ulang tap',
        (tester) async {
      tester.view.physicalSize = const Size(430, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var shouldFail = true;
      final fakeService = _FakeMenuService(() {
        if (shouldFail) {
          return Stream<List<MenuModel>>.error(
            const MenuFailure('Gagal memuat data uji.'),
          );
        }
        return Stream<List<MenuModel>>.value(sampleMenus);
      });
      final cartService = CartService();
      addTearDown(cartService.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomerBerandaTab(
              menuService: fakeService,
              cartService: cartService,
              userName: 'Budi',
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Gagal Memuat Menu'), findsOneWidget);
      expect(find.text('Muat Ulang'), findsOneWidget);

      shouldFail = false;
      await tester.tap(find.text('Muat Ulang'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(fakeService.watchCalls, 2);
      expect(find.text('Menu Populer'), findsOneWidget);
      expect(find.text('Rekomendasi Untukmu'), findsOneWidget);
      expect(find.text('Sate Ayam Annie'), findsWidgets);
    });

    testWidgets('shows empty state with Muat Ulang button', (tester) async {
      final fakeService = _FakeMenuService(
        () => Stream<List<MenuModel>>.value(const <MenuModel>[]),
      );
      final cartService = CartService();
      addTearDown(cartService.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomerBerandaTab(
              menuService: fakeService,
              cartService: cartService,
              userName: 'Budi',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum Ada Menu'), findsOneWidget);
      expect(find.text('Muat Ulang'), findsOneWidget);
    });

    testWidgets('filters search results directly from Beranda', (tester) async {
      final controller = StreamController<List<MenuModel>>();
      addTearDown(controller.close);
      final fakeService = _FakeMenuService(() => controller.stream);
      final cartService = CartService();
      addTearDown(cartService.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomerBerandaTab(
              menuService: fakeService,
              cartService: cartService,
              userName: 'Budi',
            ),
          ),
        ),
      );
      controller.add(sampleMenus);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      await tester.enterText(find.byType(TextField), 'Lontong');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Hasil pencarian "Lontong"'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(MenuCard),
          matching: find.text('Lontong'),
        ),
        findsOneWidget,
      );
      expect(find.text('Sate Kambing'), findsNothing);
    });
  });

  group('MenuCatalogTab', () {
    testWidgets('shows Muat Ulang button when empty and filters categories',
        (tester) async {
      var returnEmpty = true;
      final fakeService = _FakeMenuService(() {
        return Stream<List<MenuModel>>.value(
          returnEmpty ? const <MenuModel>[] : sampleMenus,
        );
      });
      final cartService = CartService();
      addTearDown(cartService.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MenuCatalogTab(
              menuService: fakeService,
              cartService: cartService,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum Ada Menu'), findsOneWidget);
      expect(find.text('Muat Ulang'), findsOneWidget);

      returnEmpty = false;
      await tester.tap(find.text('Muat Ulang'));
      await tester.pumpAndSettle();

      expect(find.text('Semua Menu'), findsOneWidget);
      expect(find.text('Sate Ayam Annie'), findsOneWidget);

      await tester.tap(find.text('Pendamping'));
      await tester.pumpAndSettle();

      expect(find.text('Kategori Pendamping'), findsOneWidget);
      expect(find.text('Lontong'), findsOneWidget);
      expect(find.text('Sate Ayam Annie'), findsNothing);
    });
  });
}
