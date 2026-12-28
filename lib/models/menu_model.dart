import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Model data item menu untuk koleksi Cloud Firestore `menus/{menuId}`.
///
/// Mendukung skema baru (`name`, `description`, `price`, `category`,
/// `isPopular`, `isRecommended`, `rating`, `reviewCount`, `isAvailable`,
/// `imageUrl`) sekaligus kompatibel mundur dengan skema lama (`namaMenu`,
/// `deskripsi`, `harga`, `kategori`, `isTersedia`, `updatedAt`).
///
/// Parser `fromMap` bersifat tahan terhadap variasi tipe minor di Firestore
/// (mis. `updatedAt` berupa string ISO-8601, `harga` berupa string angka,
/// atau `isAvailable`/`isPopular`/`isRecommended` yang belum diisi) agar menu
/// yang valid tidak terlewati secara diam-diam.
class MenuModel {
  const MenuModel({
    required this.id,
    required this.namaMenu,
    required this.kategori,
    required this.harga,
    required this.deskripsi,
    required this.isTersedia,
    this.isPopular = false,
    this.isRecommended = false,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.imageUrl = '',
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

  /// Urutan katalog awal Warung Sate Ayam Annie (mengikuti referensi PDF).
  static const Map<String, int> _initialMenuOrder = {
    'sate ayam annie': 0,
    'sate ayam': 0,
    'sate kambing': 1,
    'gule kambing': 2,
    'ayam bakar annie': 3,
    'ayam bakar': 3,
    'nasi putih': 4,
    'lontong': 5,
    'keripik': 6,
    'es teh manis': 7,
    'es teh': 7,
    'es jeruk segar': 8,
    'es jeruk': 8,
    'jeruk hangat': 9,
    'es kosong': 10,
  };

  /// Pemetaan fallback aset lokal jika `imageUrl` di Firestore kosong/gagal.
  static const Map<String, String> _localAssetsByMenuName = {
    'sate ayam': 'assets/images/sate_ayam.jpg',
    'sate ayam annie': 'assets/images/sate_ayam.jpg',
    'sate kambing': 'assets/images/sate_kambing.jpg',
    'ayam bakar': 'assets/images/ayam_bakar.jpg',
    'ayam bakar annie': 'assets/images/ayam_bakar.jpg',
    'keripik': 'assets/images/keripik.jpg',
    'es teh': 'assets/images/es_teh.jpg',
    'es teh manis': 'assets/images/es_teh.jpg',
    'es jeruk': 'assets/images/es_jeruk.jpg',
    'es jeruk segar': 'assets/images/es_jeruk.jpg',
    'jeruk hangat': 'assets/images/jeruk_hangat.jpg',
    'es kosong': 'assets/images/es_kosong.jpg',
  };

  final String id;
  final String namaMenu;
  final String kategori;
  final double harga;
  final String deskripsi;
  final bool isTersedia;
  final bool isPopular;
  final bool isRecommended;
  final double rating;
  final int reviewCount;
  final String imageUrl;
  final DateTime? updatedAt;

  // Alias skema baru agar kode UI/helper baru mudah dibaca tanpa memutus
  // kompatibilitas dengan halaman admin & keranjang yang sudah ada.
  String get name => namaMenu;
  String get description => deskripsi;
  double get price => harga;
  String get category => kategori;
  bool get isAvailable => isTersedia;

  /// Memastikan `imageUrl` adalah URL HTTP/HTTPS valid sebelum dirender.
  bool get hasValidImageUrl {
    final trimmed = imageUrl.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    return uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;
  }

  /// Path aset lokal fallback untuk item menu ini bila `imageUrl` kosong atau
  /// gagal dimuat. Mengembalikan `null` jika tidak ada aset lokal yang cocok.
  String? get localAssetPath {
    final normalized = namaMenu.trim().toLowerCase().replaceAll(
      RegExp(r'\s+'),
      ' ',
    );
    final exact = _localAssetsByMenuName[normalized];
    if (exact != null) return exact;

    if (normalized.contains('sate kambing')) {
      return 'assets/images/sate_kambing.jpg';
    }
    if (normalized.contains('sate ayam')) {
      return 'assets/images/sate_ayam.jpg';
    }
    if (normalized.contains('ayam bakar')) {
      return 'assets/images/ayam_bakar.jpg';
    }
    if (normalized.contains('keripik')) {
      return 'assets/images/keripik.jpg';
    }
    if (normalized.contains('es teh')) {
      return 'assets/images/es_teh.jpg';
    }
    if (normalized.contains('es jeruk')) {
      return 'assets/images/es_jeruk.jpg';
    }
    if (normalized.contains('jeruk hangat')) {
      return 'assets/images/jeruk_hangat.jpg';
    }
    if (normalized.contains('es kosong')) {
      return 'assets/images/es_kosong.jpg';
    }
    return null;
  }

  /// Format rating 1 desimal, mis. `4.9`.
  String get ratingFormatted => rating.toStringAsFixed(1);

  /// Format harga dalam Rupiah, mis. `28000` -> `Rp 28.000`.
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
  /// urutan katalog Warung Sate Ayam Annie, lalu abjad `namaMenu`.
  static int compareForDisplay(MenuModel a, MenuModel b) {
    final catA = _categoryOrder[a.kategori] ?? 99;
    final catB = _categoryOrder[b.kategori] ?? 99;
    if (catA != catB) return catA.compareTo(catB);

    final initA = _initialMenuOrder[a.namaMenu.toLowerCase()] ?? 999;
    final initB = _initialMenuOrder[b.namaMenu.toLowerCase()] ?? 999;
    if (initA != initB) return initA.compareTo(initB);

    return a.namaMenu.toLowerCase().compareTo(b.namaMenu.toLowerCase());
  }

  /// Membandingkan dua menu unggulan berdasarkan rating tertinggi, jumlah
  /// ulasan terbanyak, lalu urutan katalog.
  static int compareFeatured(MenuModel a, MenuModel b) {
    final ratingCompare = b.rating.compareTo(a.rating);
    if (ratingCompare != 0) return ratingCompare;

    final reviewCompare = b.reviewCount.compareTo(a.reviewCount);
    if (reviewCompare != 0) return reviewCompare;

    return compareForDisplay(a, b);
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
        deskripsi.toLowerCase().contains(normalizedQuery) ||
        kategori.toLowerCase().contains(normalizedQuery);
  }

  /// Mengonversi objek ke map Firestore sesuai skema seed terbaru.
  Map<String, dynamic> toSeedMap({bool includeUpdatedAt = false}) {
    return {
      'name': namaMenu.trim(),
      'description': deskripsi.trim(),
      'price': harga.round(),
      'category': kategori,
      'isPopular': isPopular,
      'isRecommended': isRecommended,
      'rating': rating,
      'reviewCount': reviewCount,
      'isAvailable': isTersedia,
      'imageUrl': imageUrl.trim(),
      if (includeUpdatedAt) 'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// Mengembalikan daftar catatan ketidaksesuaian tipe/field pada dokumen
  /// mentah Firestore (untuk keperluan audit di `tool/sync_initial_menus.dart`).
  static List<String> auditDataIssues(Map<String, dynamic> data) {
    final issues = <String>[];

    final rawName = data['name'] ?? data['namaMenu'];
    if (rawName is! String || rawName.trim().isEmpty) {
      issues.add('name/namaMenu kosong atau bukan string');
    }

    final rawCategory = data['category'] ?? data['kategori'];
    if (rawCategory is! String || rawCategory.trim().isEmpty) {
      issues.add('category/kategori kosong (fallback ke Utama)');
    }

    final rawPrice = data['price'] ?? data['harga'];
    if (rawPrice is! num) {
      issues.add('price/harga bukan number (${rawPrice.runtimeType})');
    } else if (rawPrice.isNaN ||
        rawPrice.isInfinite ||
        rawPrice <= 0 ||
        rawPrice > 100000000) {
      issues.add('price/harga di luar rentang valid ($rawPrice)');
    }

    final rawDescription = data['description'] ?? data['deskripsi'];
    if (rawDescription != null && rawDescription is! String) {
      issues.add(
        'description/deskripsi bukan string (${rawDescription.runtimeType})',
      );
    }

    final rawIsAvailable = data['isAvailable'] ?? data['isTersedia'];
    if (rawIsAvailable == null) {
      issues.add('isAvailable/isTersedia belum ada (fallback ke true)');
    } else if (rawIsAvailable is! bool) {
      issues.add(
        'isAvailable/isTersedia bukan bool (${rawIsAvailable.runtimeType})',
      );
    }

    final rawIsPopular = data['isPopular'];
    if (rawIsPopular == null) {
      issues.add('isPopular belum ada (fallback ke false)');
    } else if (rawIsPopular is! bool) {
      issues.add('isPopular bukan bool (${rawIsPopular.runtimeType})');
    }

    final rawIsRecommended = data['isRecommended'];
    if (rawIsRecommended == null) {
      issues.add('isRecommended belum ada (fallback ke false)');
    } else if (rawIsRecommended is! bool) {
      issues.add('isRecommended bukan bool (${rawIsRecommended.runtimeType})');
    }

    final rawRating = data['rating'];
    if (rawRating != null && rawRating is! num) {
      issues.add('rating bukan number (${rawRating.runtimeType})');
    }

    final rawReviewCount = data['reviewCount'];
    if (rawReviewCount != null && rawReviewCount is! num) {
      issues.add('reviewCount bukan number (${rawReviewCount.runtimeType})');
    }

    final rawImageUrl = data['imageUrl'];
    if (rawImageUrl != null && rawImageUrl is! String) {
      issues.add('imageUrl bukan string (${rawImageUrl.runtimeType})');
    }

    final rawUpdatedAt = data['updatedAt'];
    if (rawUpdatedAt != null && rawUpdatedAt is! Timestamp) {
      issues.add('updatedAt bukan Timestamp (${rawUpdatedAt.runtimeType})');
    }

    return issues;
  }

  /// Parsing angka yang toleran terhadap string seperti `"28000"`, `"28.000"`,
  /// `"28,000"`, `"28.000,00"`, atau `"Rp 28.000"`.
  static double? parseFlexibleNumber(Object? raw) {
    if (raw is num) {
      if (raw.isNaN || raw.isInfinite) return null;
      return raw.toDouble();
    }
    if (raw is String) {
      var cleaned = raw.trim();
      if (cleaned.isEmpty) return null;
      cleaned = cleaned.replaceAll(RegExp(r'rp', caseSensitive: false), '');
      cleaned = cleaned.replaceAll(' ', '');
      // Format Rupiah bertitik ribuan dengan koma desimal, mis. "18.000,00".
      if (RegExp(r'^\d{1,3}(\.\d{3})+,\d+$').hasMatch(cleaned)) {
        cleaned = cleaned.replaceAll('.', '').replaceAll(',', '.');
      } else if (RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(cleaned)) {
        // Format Rupiah bertitik ribuan, mis. "28.000" atau "1.250.000".
        cleaned = cleaned.replaceAll('.', '');
      } else if (RegExp(r'^\d{1,3}(,\d{3})+$').hasMatch(cleaned)) {
        // Format ribuan berkoma, mis. "18,000".
        cleaned = cleaned.replaceAll(',', '');
      } else if (RegExp(r'^\d{1,3}(,\d{3})+\.\d+$').hasMatch(cleaned)) {
        // Format ribuan berkoma dengan titik desimal, mis. "18,000.00".
        cleaned = cleaned.replaceAll(',', '');
      } else {
        cleaned = cleaned.replaceAll(',', '.');
      }
      final parsed = double.tryParse(cleaned);
      if (parsed == null || parsed.isNaN || parsed.isInfinite) return null;
      return parsed;
    }
    return null;
  }

  /// Parsing boolean yang toleran terhadap string `'true'` / `'false'` / `'1'` / `'0'`.
  static bool? parseFlexibleBool(Object? raw) {
    if (raw is bool) return raw;
    if (raw is num) {
      if (raw == 1) return true;
      if (raw == 0) return false;
      return null;
    }
    if (raw is String) {
      final normalized = raw.trim().toLowerCase();
      if (normalized == 'true' || normalized == '1' || normalized == 'ya') {
        return true;
      }
      if (normalized == 'false' || normalized == '0' || normalized == 'tidak') {
        return false;
      }
    }
    return null;
  }

  /// Mengambil nilai field dengan pencocokan key yang mengabaikan spasi
  /// tepi & huruf besar/kecil agar dokumen hasil input manual di Firebase
  /// Console (mis. `'name '`, `'NamaMenu'`, atau `'nama_menu'`) tetap terbaca.
  static Map<String, dynamic> _normalizeKeys(Map<String, dynamic> data) {
    final normalized = <String, dynamic>{};
    for (final entry in data.entries) {
      final cleanKey = entry.key.trim().toLowerCase();
      normalized.putIfAbsent(cleanKey, () => entry.value);
    }
    return normalized;
  }

  static String? _pickNonEmptyString(
    Map<String, dynamic> normalized,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = normalized[key.toLowerCase()];
      if (value is String) {
        final trimmed = value.trim();
        if (trimmed.isNotEmpty) return trimmed;
      }
    }
    return null;
  }

  static String _pickAnyString(
    Map<String, dynamic> normalized,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = normalized[key.toLowerCase()];
      if (value is String) return value.trim();
    }
    return '';
  }

  static double? _pickPositiveNumber(
    Map<String, dynamic> normalized,
    List<String> keys, {
    required double maxValue,
  }) {
    for (final key in keys) {
      final parsed = parseFlexibleNumber(normalized[key.toLowerCase()]);
      if (parsed != null && parsed > 0 && parsed <= maxValue) {
        return parsed;
      }
    }
    return null;
  }

  static double? _pickNumber(
    Map<String, dynamic> normalized,
    List<String> keys,
  ) {
    for (final key in keys) {
      final parsed = parseFlexibleNumber(normalized[key.toLowerCase()]);
      if (parsed != null) return parsed;
    }
    return null;
  }

  static bool? _pickBool(Map<String, dynamic> normalized, List<String> keys) {
    for (final key in keys) {
      final parsed = parseFlexibleBool(normalized[key.toLowerCase()]);
      if (parsed != null) return parsed;
    }
    return null;
  }

  static Object? _pickRaw(Map<String, dynamic> normalized, List<String> keys) {
    for (final key in keys) {
      final value = normalized[key.toLowerCase()];
      if (value != null) return value;
    }
    return null;
  }

  /// Membaca dokumen `menus/{menuId}` secara aman.
  /// Mengembalikan `null` hanya jika data benar-benar tidak dapat digunakan
  /// (mis. nama kosong atau harga tidak valid/<= 0) agar 1 dokumen rusak
  /// tidak mematahkan seluruh daftar katalog.
  static MenuModel? tryFromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    try {
      return MenuModel.fromFirestore(doc);
    } on FormatException catch (e) {
      debugPrint('Dokumen menus/${doc.id} dilewati (data: ${doc.data()}): $e');
      return null;
    }
  }

  factory MenuModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) {
      throw const FormatException('Data dokumen menu kosong.');
    }

    return MenuModel.fromMap(id: doc.id, data: data);
  }

  factory MenuModel.fromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    final normalized = _normalizeKeys(data);

    final pickedName = _pickNonEmptyString(normalized, const [
      'name',
      'namaMenu',
      'nama_menu',
      'nama',
      'title',
    ]);
    if (pickedName == null) {
      throw const FormatException('Field name/namaMenu tidak valid.');
    }
    final safeName = pickedName.length > 100
        ? pickedName.substring(0, 100)
        : pickedName;

    final pickedCategory = _pickNonEmptyString(normalized, const [
      'category',
      'kategori',
      'category_name',
    ]);
    final safeCategory = (pickedCategory != null && pickedCategory.length <= 50)
        ? pickedCategory
        : kategoriUtama;

    final parsedPrice = _pickPositiveNumber(normalized, const [
      'price',
      'harga',
      'hargaMenu',
      'harga_menu',
    ], maxValue: 100000000);
    if (parsedPrice == null) {
      throw const FormatException('Field price/harga tidak valid.');
    }

    var safeDescription = _pickAnyString(normalized, const [
      'description',
      'deskripsi',
      'desc',
    ]);
    if (safeDescription.length > 500) {
      safeDescription = safeDescription.substring(0, 500);
    }

    final parsedAvailable =
        _pickBool(normalized, const [
          'isAvailable',
          'isTersedia',
          'is_available',
          'is_tersedia',
          'available',
          'tersedia',
        ]) ??
        true;
    final parsedPopular =
        _pickBool(normalized, const ['isPopular', 'is_popular', 'populer']) ??
        false;
    final parsedRecommended =
        _pickBool(normalized, const [
          'isRecommended',
          'is_recommended',
          'rekomendasi',
        ]) ??
        false;

    final parsedRating = (_pickNumber(normalized, const ['rating']) ?? 0.0)
        .clamp(0.0, 5.0);
    final parsedReviewRaw =
        _pickNumber(normalized, const ['reviewCount', 'review_count']) ?? 0.0;
    final parsedReviewCount = parsedReviewRaw < 0 ? 0 : parsedReviewRaw.round();

    final pickedImageUrl = _pickAnyString(normalized, const [
      'imageUrl',
      'image_url',
      'image',
    ]);
    final safeImageUrl = pickedImageUrl.length <= 1000 ? pickedImageUrl : '';

    DateTime? parsedUpdatedAt;
    final rawUpdatedAt = _pickRaw(normalized, const [
      'updatedAt',
      'updated_at',
    ]);
    if (rawUpdatedAt is Timestamp) {
      parsedUpdatedAt = rawUpdatedAt.toDate();
    } else if (rawUpdatedAt is DateTime) {
      parsedUpdatedAt = rawUpdatedAt;
    } else if (rawUpdatedAt is String) {
      parsedUpdatedAt = DateTime.tryParse(rawUpdatedAt.trim());
    }

    return MenuModel(
      id: id,
      namaMenu: safeName,
      kategori: safeCategory,
      harga: parsedPrice,
      deskripsi: safeDescription,
      isTersedia: parsedAvailable,
      isPopular: parsedPopular,
      isRecommended: parsedRecommended,
      rating: parsedRating,
      reviewCount: parsedReviewCount,
      imageUrl: safeImageUrl,
      updatedAt: parsedUpdatedAt,
    );
  }
}
