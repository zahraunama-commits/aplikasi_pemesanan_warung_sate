import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_kelompok_keren/models/menu_model.dart';

/// Model satu item di dalam array `orders/{orderId}.items`.
class OrderItemModel {
  const OrderItemModel({
    required this.menuId,
    required this.namaMenu,
    required this.hargaSnapshot,
    required this.qty,
    required this.subtotal,
  });

  final String menuId;
  final String namaMenu;
  final double hargaSnapshot;
  final int qty;
  final double subtotal;

  String get hargaFormatted => MenuModel.formatRupiah(hargaSnapshot);
  String get subtotalFormatted => MenuModel.formatRupiah(subtotal);

  factory OrderItemModel.fromMap(Map<String, dynamic> map) {
    final menuId = map['menuId'];
    final namaMenu = map['namaMenu'];
    final rawHarga = map['hargaSnapshot'];
    final rawQty = map['qty'];
    final rawSubtotal = map['subtotal'];

    if (menuId is! String || menuId.trim().isEmpty) {
      throw const FormatException('Field items.menuId tidak valid.');
    }
    if (namaMenu is! String || namaMenu.trim().isEmpty) {
      throw const FormatException('Field items.namaMenu tidak valid.');
    }
    if (rawHarga is! num || rawHarga.isNaN || rawHarga.isInfinite || rawHarga <= 0) {
      throw const FormatException('Field items.hargaSnapshot tidak valid.');
    }
    if (rawQty is! int || rawQty <= 0) {
      throw const FormatException('Field items.qty tidak valid.');
    }
    if (rawSubtotal is! num ||
        rawSubtotal.isNaN ||
        rawSubtotal.isInfinite ||
        rawSubtotal <= 0) {
      throw const FormatException('Field items.subtotal tidak valid.');
    }

    return OrderItemModel(
      menuId: menuId.trim(),
      namaMenu: namaMenu.trim(),
      hargaSnapshot: rawHarga.toDouble(),
      qty: rawQty,
      subtotal: rawSubtotal.toDouble(),
    );
  }

  static OrderItemModel? tryFromMap(dynamic raw) {
    if (raw is! Map) return null;
    try {
      return OrderItemModel.fromMap(Map<String, dynamic>.from(raw));
    } on FormatException {
      return null;
    }
  }
}

/// Model data pesanan untuk koleksi Cloud Firestore `orders/{orderId}`.
///
/// Selaras dengan `firestore.rules`:
/// - Nilai status yang valid untuk ditulis ke Firestore hanya:
///   `'Menunggu'`, `'Diproses'`, `'Selesai'`, `'Dibatalkan'`.
/// - Saat membaca, nilai alias seperti `'Pending'` atau `'Diantar'` tetap
///   dikenali agar dokumen lama/seed eksternal tidak mematahkan daftar pesanan.
class OrderModel {
  const OrderModel({
    required this.id,
    required this.userId,
    required this.namaPemesan,
    required this.nomorMeja,
    required this.tipePesanan,
    required this.items,
    required this.totalHarga,
    required this.catatan,
    required this.status,
    this.createdAt,
  });

  // Status kanonik sesuai firestore.rules.
  static const String statusMenunggu = 'Menunggu';
  static const String statusDiproses = 'Diproses';
  static const String statusSelesai = 'Selesai';
  static const String statusDibatalkan = 'Dibatalkan';

  /// Daftar status yang boleh ditulis ke Firestore sesuai `firestore.rules`.
  static const List<String> allowedStatuses = [
    statusMenunggu,
    statusDiproses,
    statusSelesai,
    statusDibatalkan,
  ];

  // Label tab filter pada halaman Kelola Pesanan.
  static const String filterSemua = 'Semua';
  static const String filterPending = 'Pending';
  static const String filterDiproses = 'Diproses';
  static const String filterDiantar = 'Diantar';
  static const String filterSelesai = 'Selesai';
  static const String filterDibatalkan = 'Dibatalkan';

  static const List<String> adminFilterTabs = [
    filterSemua,
    filterPending,
    filterDiproses,
    filterDiantar,
    filterSelesai,
    filterDibatalkan,
  ];

  final String id;
  final String userId;
  final String namaPemesan;
  final String nomorMeja;
  final String tipePesanan;
  final List<OrderItemModel> items;
  final double totalHarga;
  final String catatan;
  final String status;
  final DateTime? createdAt;

  String get shortId {
    final clean = id.trim();
    if (clean.length <= 6) return clean.toUpperCase();
    return clean.substring(clean.length - 6).toUpperCase();
  }

  String get totalHargaFormatted => MenuModel.formatRupiah(totalHarga);

  int get totalItemQty => items.fold(0, (total, item) => total + item.qty);

  String get normalizedStatus => status.trim().toLowerCase();

  bool get isPending =>
      normalizedStatus == 'menunggu' || normalizedStatus == 'pending';

  bool get isDiproses => normalizedStatus == 'diproses';

  bool get isDiantar => normalizedStatus == 'diantar';

  bool get isSelesai => normalizedStatus == 'selesai';

  bool get isDibatalkan => normalizedStatus == 'dibatalkan';

  /// Menentukan apakah pesanan dihitung sebagai pendapatan (mengecualikan batal).
  bool get countsAsRevenue => !isDibatalkan;

  /// Label status ringkas untuk ditampilkan di UI.
  String get statusLabel {
    if (isPending) return statusMenunggu;
    if (isDiproses) return statusDiproses;
    if (isDiantar) return 'Diantar';
    if (isSelesai) return statusSelesai;
    if (isDibatalkan) return statusDibatalkan;
    return status;
  }

  /// Status berikutnya yang valid menurut `firestore.rules` untuk aksi cepat.
  String? get nextAllowedStatus {
    if (isPending) return statusDiproses;
    if (isDiproses || isDiantar) return statusSelesai;
    return null;
  }

  String get tipeDanMejaLabel {
    if (tipePesanan == 'Dine-in' && nomorMeja.trim().isNotEmpty) {
      return 'Dine-in · Meja ${nomorMeja.trim()}';
    }
    return tipePesanan;
  }

  String get itemSummary {
    if (items.isEmpty) return 'Tidak ada detail item';
    final preview = items
        .take(2)
        .map((item) => '${item.qty}x ${item.namaMenu}')
        .join(', ');
    if (items.length <= 2) return preview;
    return '$preview +${items.length - 2} lainnya';
  }

  bool matchesFilter(String filter) {
    switch (filter) {
      case filterSemua:
        return true;
      case filterPending:
        return isPending;
      case filterDiproses:
        return isDiproses;
      case filterDiantar:
        return isDiantar;
      case filterSelesai:
        return isSelesai;
      case filterDibatalkan:
        return isDibatalkan;
      default:
        return normalizedStatus == filter.trim().toLowerCase();
    }
  }

  static bool isWritableStatus(String value) {
    return allowedStatuses.contains(value);
  }

  /// Mengurutkan pesanan dari terbaru ke terlama berdasarkan `createdAt`.
  static int compareNewestFirst(OrderModel a, OrderModel b) {
    final timeA = a.createdAt;
    final timeB = b.createdAt;
    if (timeA == null && timeB == null) {
      return a.id.compareTo(b.id);
    }
    if (timeA == null) return 1;
    if (timeB == null) return -1;
    return timeB.compareTo(timeA);
  }

  /// Membaca dokumen `orders/{orderId}` secara aman agar 1 dokumen rusak
  /// tidak mematahkan seluruh daftar pesanan admin.
  static OrderModel? tryFromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    try {
      return OrderModel.fromFirestore(doc);
    } on FormatException catch (e) {
      debugPrint('Dokumen orders/${doc.id} dilewati (format tidak valid): $e');
      return null;
    }
  }

  factory OrderModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    if (data == null) {
      throw const FormatException('Data dokumen pesanan kosong.');
    }

    final userId = data['userId'];
    final namaPemesan = data['namaPemesan'];
    final nomorMeja = data['nomorMeja'];
    final tipePesanan = data['tipePesanan'];
    final rawItems = data['items'];
    final rawTotalHarga = data['totalHarga'];
    final catatan = data['catatan'];
    final status = data['status'];
    final rawCreatedAt = data['createdAt'];

    if (userId is! String || userId.trim().isEmpty) {
      throw const FormatException('Field userId tidak valid.');
    }
    if (namaPemesan is! String || namaPemesan.trim().isEmpty) {
      throw const FormatException('Field namaPemesan tidak valid.');
    }
    if (tipePesanan is! String || tipePesanan.trim().isEmpty) {
      throw const FormatException('Field tipePesanan tidak valid.');
    }
    if (rawItems is! List || rawItems.isEmpty) {
      throw const FormatException('Field items kosong atau tidak valid.');
    }

    final parsedItems = <OrderItemModel>[];
    for (final rawItem in rawItems) {
      final item = OrderItemModel.tryFromMap(rawItem);
      if (item != null) {
        parsedItems.add(item);
      }
    }
    if (parsedItems.isEmpty) {
      throw const FormatException('Tidak ada elemen items yang valid.');
    }

    if (rawTotalHarga is! num ||
        rawTotalHarga.isNaN ||
        rawTotalHarga.isInfinite ||
        rawTotalHarga <= 0) {
      throw const FormatException('Field totalHarga tidak valid.');
    }
    if (status is! String || status.trim().isEmpty) {
      throw const FormatException('Field status tidak valid.');
    }

    DateTime? parsedCreatedAt;
    if (rawCreatedAt is Timestamp) {
      parsedCreatedAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is DateTime) {
      parsedCreatedAt = rawCreatedAt;
    } else if (rawCreatedAt != null) {
      throw const FormatException('Field createdAt tidak valid.');
    }

    return OrderModel(
      id: doc.id,
      userId: userId.trim(),
      namaPemesan: namaPemesan.trim(),
      nomorMeja: nomorMeja is String ? nomorMeja.trim() : '',
      tipePesanan: tipePesanan.trim(),
      items: parsedItems,
      totalHarga: rawTotalHarga.toDouble(),
      catatan: catatan is String ? catatan.trim() : '',
      status: status.trim(),
      createdAt: parsedCreatedAt,
    );
  }
}
