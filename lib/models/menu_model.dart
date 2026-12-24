import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Model data item menu untuk koleksi Cloud Firestore `menus/{menuId}`.
class MenuModel {
  const MenuModel({
    required this.id,
    required this.namaMenu,
    required this.kategori,
    required this.harga,
    required this.deskripsi,
    required this.isTersedia,
    this.updatedAt,
  });

  static const String kategoriSemua = 'Semua';
  static const String kategoriUtama = 'Utama';
  static const String kategoriPendamping = 'Pendamping';
  static const String kategoriMinuman = 'Minuman';

  /// Daftar kategori valid di Firestore sesuai `firestore.rules`.
  static const List<String> validCategories = [
    kategoriUtama,
    kategoriPendamping,
    kategoriMinuman,
  ];

  /// Daftar opsi filter kategori pada tab katalog pelanggan.
  static const List<String> filterCategories = [
    kategoriSemua,
    kategoriUtama,
    kategoriPendamping,
    kategoriMinuman,
  ];

  /// Urutan prioritas tampilan kategori pada daftar menu.
  static const Map<String, int> _categoryOrder = {
    kategoriUtama: 0,
    kategoriPendamping: 1,
    kategoriMinuman: 2,
  };

  /// Urutan katalog awal Warung Sate Ayam Annie (8 item).
  static const Map<String, int> _initialMenuOrder = {
    'sate ayam': 0,
    'sate kambing': 1,
    'ayam bakar': 2,
    'keripik': 3,
    'es teh': 4,
    'es jeruk': 5,
    'jeruk hangat': 6,
    'es kosong': 7,
  };

  final String id;
  final String namaMenu;
  final String kategori;
  final double harga;
  final String deskripsi;
  final bool isTersedia;
  final DateTime? updatedAt;

  /// Format harga dalam Rupiah, mis. `18000` -> `Rp 18.000`.
  String get hargaFormatted => formatRupiah(harga);

  static String formatRupiah(num value) {
    final rounded = value.round();
    final isNegative = rounded < 0;
    final digits = rounded.abs().toString();
    final buffer = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write('.');
      }
    }

    return isNegative ? '-Rp $buffer' : 'Rp $buffer';
  }

  static bool isValidCategory(String? value) {
    return value != null && validCategories.contains(value);
  }

  /// Membandingkan dua menu: kategori (Utama → Pendamping → Minuman),
  /// urutan 8 menu awal, lalu abjad `namaMenu`.
  static int compareForDisplay(MenuModel a, MenuModel b) {
    final catA = _categoryOrder[a.kategori] ?? 99;
    final catB = _categoryOrder[b.kategori] ?? 99;
    if (catA != catB) return catA.compareTo(catB);

    final initA = _initialMenuOrder[a.namaMenu.toLowerCase()] ?? 999;
    final initB = _initialMenuOrder[b.namaMenu.toLowerCase()] ?? 999;
    if (initA != initB) return initA.compareTo(initB);

    return a.namaMenu.toLowerCase().compareTo(b.namaMenu.toLowerCase());
  }

  /// Memeriksa apakah menu cocok dengan filter kategori dan kata kunci.
  bool matchesFilter({
    required String selectedCategory,
    required String query,
  }) {
    if (selectedCategory != kategoriSemua && kategori != selectedCategory) {
      return false;
    }

    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) {
      return true;
    }

    return namaMenu.toLowerCase().contains(normalizedQuery) ||
        deskripsi.toLowerCase().contains(normalizedQuery);
  }

  /// Membaca dokumen `menus/{menuId}` secara ketat sesuai `firestore.rules`.
  /// Mengembalikan `null` jika data dokumen tidak valid agar 1 dokumen rusak
  /// tidak mematahkan seluruh daftar katalog.
  static MenuModel? tryFromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    try {
      return MenuModel.fromFirestore(doc);
    } on FormatException catch (e) {
      debugPrint('Dokumen menus/${doc.id} dilewati (format tidak valid): $e');
      return null;
    }
  }

  factory MenuModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    if (data == null) {
      throw const FormatException('Data dokumen menu kosong.');
    }

    final namaMenu = data['namaMenu'];
    final kategori = data['kategori'];
    final rawHarga = data['harga'];
    final deskripsi = data['deskripsi'];
    final isTersedia = data['isTersedia'];
    final rawUpdatedAt = data['updatedAt'];

    if (namaMenu is! String ||
        namaMenu.trim().isEmpty ||
        namaMenu.trim().length > 100) {
      throw const FormatException('Field namaMenu tidak valid.');
    }
    if (kategori is! String || !isValidCategory(kategori)) {
      throw const FormatException('Field kategori tidak dikenali.');
    }
    if (rawHarga is! num ||
        rawHarga.isNaN ||
        rawHarga.isInfinite ||
        rawHarga <= 0 ||
        rawHarga > 100000000) {
      throw const FormatException('Field harga tidak valid.');
    }
    if (deskripsi is! String || deskripsi.length > 500) {
      throw const FormatException('Field deskripsi tidak valid.');
    }
    if (isTersedia is! bool) {
      throw const FormatException('Field isTersedia tidak valid.');
    }

    DateTime? parsedUpdatedAt;
    if (rawUpdatedAt is Timestamp) {
      parsedUpdatedAt = rawUpdatedAt.toDate();
    } else if (rawUpdatedAt != null) {
      throw const FormatException('Field updatedAt tidak valid.');
    }

    return MenuModel(
      id: doc.id,
      namaMenu: namaMenu.trim(),
      kategori: kategori,
      harga: rawHarga.toDouble(),
      deskripsi: deskripsi.trim(),
      isTersedia: isTersedia,
      updatedAt: parsedUpdatedAt,
    );
  }
}
