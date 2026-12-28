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

/// Layanan baca real-time untuk koleksi Cloud Firestore `menus`.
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
              'Pastikan Anda sudah login dengan akun yang valid.';
        case 'unauthenticated':
          return 'Sesi Anda telah berakhir. Silakan masuk kembali.';
        default:
          return 'Gagal memuat daftar menu dari server. Silakan coba lagi.';
      }
    }
    debugPrint('MenuService error tak terduga: $error');
    return 'Terjadi kesalahan saat memuat daftar menu. Silakan coba lagi.';
  }
}
