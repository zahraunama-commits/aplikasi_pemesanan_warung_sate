import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_kelompok_keren/models/menu_model.dart';

/// Exception terkontrol untuk menampilkan pesan error katalog menu dalam
/// Bahasa Indonesia yang mudah dipahami pengguna.
class MenuFailure implements Exception {
  const MenuFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

/// Layanan baca & tulis real-time untuk koleksi Cloud Firestore `menus`.
class MenuService {
  MenuService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _menusRef =>
      _firestore.collection('menus');

  /// Stream real-time seluruh menu valid dari koleksi `menus`, diurutkan
  /// berdasarkan kategori (`Utama` → `Pendamping` → `Minuman`), urutan katalog
  /// Warung Sate Ayam Annie, lalu abjad nama menu.
  Stream<List<MenuModel>> watchMenus() {
    return _menusRef.snapshots().map(_parseAndSortMenus);
  }

  /// Query real-time menu populer (`isPopular == true`) tanpa composite index.
  Stream<List<MenuModel>> watchPopularMenus() {
    return _menusRef
        .where('isPopular', isEqualTo: true)
        .snapshots()
        .map((snapshot) => _parseAndSortMenus(snapshot, featured: true));
  }

  /// Query real-time menu rekomendasi (`isRecommended == true`) tanpa
  /// composite index.
  Stream<List<MenuModel>> watchRecommendedMenus() {
    return _menusRef
        .where('isRecommended', isEqualTo: true)
        .snapshots()
        .map((snapshot) => _parseAndSortMenus(snapshot, featured: true));
  }

  /// Menambahkan dokumen menu baru ke koleksi `menus` menggunakan skema v2
  /// sesuai `firestore.rules` (hanya diizinkan untuk akun `role: 'admin'`).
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
    final payload = _buildValidatedV2Payload(
      name: name,
      price: price,
      category: category,
      description: description,
      imageUrl: imageUrl,
      isAvailable: isAvailable,
      isPopular: isPopular,
      isRecommended: isRecommended,
      rating: rating,
      reviewCount: reviewCount,
    );

    try {
      await _menusRef.add(payload);
    } on FirebaseException catch (e) {
      throw MenuFailure(mapErrorMessage(e), code: e.code);
    } catch (e) {
      debugPrint('MenuService.createMenu error: $e');
      throw const MenuFailure('Gagal menambahkan menu. Silakan coba lagi.');
    }
  }

  /// Memperbarui dokumen menu di koleksi `menus` dengan skema v2 lengkap
  /// agar kompatibel dengan dokumen lama maupun baru (tanpa mencampur key).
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
    final payload = _buildValidatedV2Payload(
      name: name,
      price: price,
      category: category,
      description: description,
      imageUrl: imageUrl,
      isAvailable: isAvailable,
      isPopular: isPopular,
      isRecommended: isRecommended,
      rating: rating,
      reviewCount: reviewCount,
    );

    try {
      await _menusRef.doc(menuId).set(payload);
    } on FirebaseException catch (e) {
      throw MenuFailure(mapErrorMessage(e), code: e.code);
    } catch (e) {
      debugPrint('MenuService.updateMenu error: $e');
      throw const MenuFailure('Gagal memperbarui menu. Silakan coba lagi.');
    }
  }

  /// Mengubah status ketersediaan (`isAvailable`) menu secara real-time.
  /// Menggunakan skema v2 lengkap + `serverTimestamp` agar aman untuk dokumen
  /// lama maupun v2 sesuai `firestore.rules`.
  Future<void> toggleMenuAvailability({
    required MenuModel menu,
    required bool isAvailable,
  }) {
    final safeCategory = MenuModel.isValidCategory(menu.kategori)
        ? menu.kategori
        : MenuModel.kategoriUtama;
    final rawImage = menu.imageUrl.trim();
    final safeImage = (rawImage.isEmpty ||
            rawImage.startsWith('https://') ||
            rawImage.startsWith('http://'))
        ? rawImage
        : '';

    return updateMenu(
      menuId: menu.id,
      name: menu.namaMenu,
      price: menu.harga,
      category: safeCategory,
      description: menu.deskripsi,
      imageUrl: safeImage,
      isAvailable: isAvailable,
      isPopular: menu.isPopular,
      isRecommended: menu.isRecommended,
      rating: menu.rating,
      reviewCount: menu.reviewCount,
    );
  }

  /// Menghapus dokumen menu dari koleksi `menus` (khusus admin).
  Future<void> deleteMenu(String menuId) async {
    try {
      await _menusRef.doc(menuId).delete();
    } on FirebaseException catch (e) {
      throw MenuFailure(mapErrorMessage(e), code: e.code);
    } catch (e) {
      debugPrint('MenuService.deleteMenu error: $e');
      throw const MenuFailure('Gagal menghapus menu. Silakan coba lagi.');
    }
  }

  Map<String, dynamic> _buildValidatedV2Payload({
    required String name,
    required double price,
    required String category,
    required String description,
    required String imageUrl,
    required bool isAvailable,
    required bool isPopular,
    required bool isRecommended,
    required double rating,
    required int reviewCount,
  }) {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty || trimmedName.length > 100) {
      throw const MenuFailure('Nama menu wajib diisi (maksimal 100 karakter).');
    }
    if (price.isNaN || price.isInfinite || price <= 0 || price > 100000000) {
      throw const MenuFailure('Harga menu harus lebih dari 0.');
    }
    if (!MenuModel.isValidCategory(category)) {
      throw const MenuFailure(
        'Kategori harus salah satu dari: Utama, Pendamping, atau Minuman.',
      );
    }
    final trimmedDescription = description.trim();
    if (trimmedDescription.length > 500) {
      throw const MenuFailure('Deskripsi maksimal 500 karakter.');
    }
    final trimmedImageUrl = imageUrl.trim();
    if (trimmedImageUrl.length > 1000 ||
        (trimmedImageUrl.isNotEmpty &&
            !trimmedImageUrl.startsWith('https://') &&
            !trimmedImageUrl.startsWith('http://'))) {
      throw const MenuFailure(
        'URL gambar harus kosong atau diawali http:// / https://.',
      );
    }

    final safeRating = rating.clamp(0.0, 5.0).toDouble();
    final safeReviewCount = reviewCount.clamp(0, 10000000);

    return {
      'name': trimmedName,
      'description': trimmedDescription,
      'price': price.round(),
      'category': category,
      'isPopular': isPopular,
      'isRecommended': isRecommended,
      'rating': safeRating,
      'reviewCount': safeReviewCount,
      'isAvailable': isAvailable,
      'imageUrl': trimmedImageUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  List<MenuModel> _parseAndSortMenus(
    QuerySnapshot<Map<String, dynamic>> snapshot, {
    bool featured = false,
  }) {
    final menus = <MenuModel>[];
    for (final doc in snapshot.docs) {
      final parsed = MenuModel.tryFromFirestore(doc);
      if (parsed != null) {
        menus.add(parsed);
      }
    }
    if (menus.length != snapshot.docs.length) {
      debugPrint(
        'MenuService: ${snapshot.docs.length} dokumen diterima dari Firestore, '
        '${menus.length} berhasil di-parse.',
      );
    }
    menus.sort(
      featured ? MenuModel.compareFeatured : MenuModel.compareForDisplay,
    );
    return menus;
  }

  /// Memetakan error stream Firestore menjadi pesan Bahasa Indonesia.
  static String mapErrorMessage(Object error) {
    if (error is MenuFailure) {
      return error.message;
    }
    if (error is FirebaseException) {
      debugPrint(
        'MenuService FirebaseException [${error.code}]: ${error.message}',
      );
      switch (error.code) {
        case 'unavailable':
        case 'deadline-exceeded':
          return 'Koneksi jaringan bermasalah atau waktu habis. '
              'Periksa internet Anda lalu coba lagi.';
        case 'permission-denied':
          return 'Akses ke katalog menu ditolak oleh aturan keamanan database. '
              'Pastikan Anda sudah login dengan akun admin yang valid.';
        case 'unauthenticated':
          return 'Sesi Anda telah berakhir. Silakan masuk kembali.';
        default:
          return 'Gagal memproses data menu di server. Silakan coba lagi.';
      }
    }
    debugPrint('MenuService error tak terduga: $error');
    return 'Terjadi kesalahan saat memproses data menu. Silakan coba lagi.';
  }
}
