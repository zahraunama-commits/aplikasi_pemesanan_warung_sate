import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_kelompok_keren/models/cart_item_model.dart';
import 'package:flutter_kelompok_keren/models/menu_model.dart';

/// Satu item di dalam array `items` pada dokumen Firestore `orders/{orderId}`.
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

  factory OrderItemModel.fromCartItem(CartItemModel item) {
    final unitPrice = item.menu.harga;
    return OrderItemModel(
      menuId: item.menu.id,
      namaMenu: item.menu.namaMenu,
      hargaSnapshot: unitPrice,
      qty: item.qty,
      subtotal: unitPrice * item.qty,
    );
  }

  factory OrderItemModel.fromMap(Map<String, dynamic> map) {
    final rawMenuId = map['menuId'] ?? map['id'] ?? '';
    final rawName = map['namaMenu'] ?? map['name'];
    final rawHarga = map['hargaSnapshot'] ?? map['harga'] ?? map['price'];
    final rawQty = map['qty'] ?? map['quantity'];
    final rawSubtotal = map['subtotal'];

    final menuId = rawMenuId is String ? rawMenuId.trim() : '';
    if (rawName is! String || rawName.trim().isEmpty) {
      throw const FormatException('Field item.namaMenu tidak valid.');
    }

    final parsedHarga = MenuModel.parseFlexibleNumber(rawHarga);
    if (parsedHarga == null || parsedHarga <= 0) {
      throw const FormatException('Field item.hargaSnapshot tidak valid.');
    }

    final parsedQtyNum = MenuModel.parseFlexibleNumber(rawQty);
    final parsedQty = parsedQtyNum?.round();
    if (parsedQty == null || parsedQty <= 0) {
      throw const FormatException('Field item.qty tidak valid.');
    }

    final parsedSubtotal =
        MenuModel.parseFlexibleNumber(rawSubtotal) ?? (parsedHarga * parsedQty);
    if (parsedSubtotal <= 0) {
      throw const FormatException('Field item.subtotal tidak valid.');
    }

    return OrderItemModel(
      menuId: menuId,
      namaMenu: rawName.trim(),
      hargaSnapshot: parsedHarga,
      qty: parsedQty,
      subtotal: parsedSubtotal,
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

  Map<String, dynamic> toMap() {
    return {
      'menuId': menuId,
      'namaMenu': namaMenu,
      'hargaSnapshot': hargaSnapshot,
      'qty': qty,
      'subtotal': subtotal,
    };
  }
}

/// Model data pesanan untuk koleksi Cloud Firestore `orders/{orderId}`.
///
/// Menggabungkan skema Checkout pelanggan (`userId`, `items`, `totalHarga`,
/// `totalPorsi`, `status`, `createdAt`) dan utilitas Panel Admin (`isPending`,
/// `countsAsRevenue`, `nextAllowedStatus`, `matchesFilter`, `isWritableStatus`).
class OrderModel {
  const OrderModel({
    required this.id,
    required this.userId,
    required this.items,
    required this.totalHarga,
    required this.status,
    int? totalPorsi,
    this.namaPemesan = '',
    this.tipePesanan = '',
    this.nomorMeja = '',
    this.catatan = '',
    this.createdAt,
  }) : _rawTotalPorsi = totalPorsi;

  // Status kanonik (selaras dengan firestore.rules yang mengizinkan
  // huruf kecil maupun kapitalisasi).
  static const String statusMenunggu = 'menunggu';
  static const String statusDiproses = 'diproses';
  static const String statusSelesai = 'selesai';
  static const String statusDibatalkan = 'dibatalkan';

  /// Daftar status yang boleh ditulis ke Firestore sesuai `firestore.rules`.
  static const List<String> allowedStatuses = [
    'Menunggu',
    'Diproses',
    'Selesai',
    'Dibatalkan',
    statusMenunggu,
    statusDiproses,
    statusSelesai,
    statusDibatalkan,
  ];

  // Label tab filter pada halaman Kelola Pesanan admin.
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

  static const String tipeTakeAway = 'Take-away';
  static const String tipeDineIn = 'Dine-in';

  static const List<String> _indonesianMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  final String id;
  final String userId;
  final List<OrderItemModel> items;
  final double totalHarga;
  final int? _rawTotalPorsi;
  final String status;
  final String namaPemesan;
  final String tipePesanan;
  final String nomorMeja;
  final String catatan;
  final DateTime? createdAt;

  int get totalItemQty => items.fold(0, (acc, item) => acc + item.qty);

  int get totalPorsi =>
      (_rawTotalPorsi != null && _rawTotalPorsi > 0)
          ? _rawTotalPorsi
          : totalItemQty;

  String get shortId {
    final cleaned = id.trim();
    if (cleaned.length <= 6) return cleaned.toUpperCase();
    return cleaned.substring(0, 6).toUpperCase();
  }

  String get totalHargaFormatted => MenuModel.formatRupiah(totalHarga);

  String get normalizedStatus => status.trim().toLowerCase();

  bool get isMenunggu =>
      normalizedStatus == 'menunggu' || normalizedStatus == 'pending';

  bool get isPending => isMenunggu;

  bool get isDiproses =>
      normalizedStatus == 'diproses' || normalizedStatus == 'processing';

  bool get isDiantar => normalizedStatus == 'diantar';

  bool get isSelesai =>
      normalizedStatus == 'selesai' || normalizedStatus == 'completed';

  bool get isDibatalkan =>
      normalizedStatus == 'dibatalkan' ||
      normalizedStatus == 'cancelled' ||
      normalizedStatus == 'canceled';

  bool get isActive => isMenunggu || isDiproses || isDiantar;

  /// Menentukan apakah pesanan dihitung sebagai pendapatan (mengecualikan batal).
  bool get countsAsRevenue => !isDibatalkan;

  String get statusLabel {
    if (isMenunggu) return 'Menunggu';
    if (isDiproses) return 'Diproses';
    if (isDiantar) return 'Diantar';
    if (isSelesai) return 'Selesai';
    if (isDibatalkan) return 'Dibatalkan';
    if (status.trim().isEmpty) return 'Menunggu';
    final trimmed = status.trim();
    return '${trimmed[0].toUpperCase()}${trimmed.substring(1)}';
  }

  /// Status berikutnya yang valid menurut `firestore.rules` untuk aksi cepat.
  String? get nextAllowedStatus {
    if (isPending) return statusDiproses;
    if (isDiproses || isDiantar) return statusSelesai;
    return null;
  }

  String get tipeDanMejaLabel {
    if (tipePesanan == tipeDineIn && nomorMeja.trim().isNotEmpty) {
      return 'Dine-in · Meja ${nomorMeja.trim()}';
    }
    return tipePesanan;
  }

  String get itemsSummary {
    if (items.isEmpty) return 'Tidak ada item';
    final preview =
        items.take(2).map((item) => '${item.qty}× ${item.namaMenu}').join(', ');
    final remaining = items.length - 2;
    return remaining > 0 ? '$preview, +$remaining lainnya' : preview;
  }

  String get itemSummary => itemsSummary;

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

  /// Format tanggal & waktu lokal ke Bahasa Indonesia, mis. `28 Des 2026, 18:45`.
  static String formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return 'Baru saja';
    final local = dateTime.toLocal();
    final day = local.day;
    final month = _indonesianMonths[local.month - 1];
    final year = local.year;
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day $month $year, $hour:$minute';
  }

  /// Mengurutkan pesanan dari yang terbaru ke yang terlama.
  /// Dokumen dengan `createdAt == null` (pending server timestamp lokal)
  /// ditempatkan paling atas.
  static int compareNewestFirst(OrderModel a, OrderModel b) {
    if (a.createdAt == null && b.createdAt == null) {
      return b.id.compareTo(a.id);
    }
    if (a.createdAt == null) return -1;
    if (b.createdAt == null) return 1;
    return b.createdAt!.compareTo(a.createdAt!);
  }

  OrderModel copyWith({
    String? id,
    String? userId,
    List<OrderItemModel>? items,
    double? totalHarga,
    int? totalPorsi,
    String? status,
    String? namaPemesan,
    String? tipePesanan,
    String? nomorMeja,
    String? catatan,
    DateTime? createdAt,
  }) {
    return OrderModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      items: items ?? this.items,
      totalHarga: totalHarga ?? this.totalHarga,
      totalPorsi: totalPorsi ?? this.totalPorsi,
      status: status ?? this.status,
      namaPemesan: namaPemesan ?? this.namaPemesan,
      tipePesanan: tipePesanan ?? this.tipePesanan,
      nomorMeja: nomorMeja ?? this.nomorMeja,
      catatan: catatan ?? this.catatan,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Payload untuk penulisan dokumen baru ke koleksi `orders`.
  Map<String, dynamic> toCreateMap() {
    final trimmedName = namaPemesan.trim();
    final trimmedTipe = tipePesanan.trim();
    final trimmedMeja = nomorMeja.trim();
    final trimmedCatatan = catatan.trim();

    return {
      'userId': userId.trim(),
      'items': items.map((item) => item.toMap()).toList(growable: false),
      'totalHarga': totalHarga,
      'totalPorsi': totalPorsi,
      'status': statusMenunggu,
      'createdAt': FieldValue.serverTimestamp(),
      if (trimmedName.isNotEmpty) 'namaPemesan': trimmedName,
      if (trimmedTipe.isNotEmpty) 'tipePesanan': trimmedTipe,
      if (trimmedMeja.isNotEmpty || trimmedTipe == tipeDineIn)
        'nomorMeja': trimmedMeja,
      if (trimmedCatatan.isNotEmpty) 'catatan': trimmedCatatan,
    };
  }

  /// Membaca dokumen `orders/{orderId}` secara aman agar satu dokumen rusak
  /// tidak mematahkan seluruh daftar pesanan.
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
    return OrderModel.fromMap(id: doc.id, data: data);
  }

  factory OrderModel.fromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    final rawUserId = data['userId'];
    if (rawUserId is! String || rawUserId.trim().isEmpty) {
      throw const FormatException('Field userId tidak valid.');
    }

    final rawItems = data['items'];
    if (rawItems is! List || rawItems.isEmpty) {
      throw const FormatException('Field items tidak valid.');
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

    final computedPorsi =
        parsedItems.fold<int>(0, (acc, item) => acc + item.qty);
    final rawTotalPorsi = MenuModel.parseFlexibleNumber(data['totalPorsi']);
    final totalPorsi = (rawTotalPorsi != null && rawTotalPorsi > 0)
        ? rawTotalPorsi.round()
        : computedPorsi;

    final computedTotal =
        parsedItems.fold<double>(0, (acc, item) => acc + item.subtotal);
    final rawTotalHarga = MenuModel.parseFlexibleNumber(
      data['totalHarga'] ?? data['total'],
    );
    final totalHarga = (rawTotalHarga != null && rawTotalHarga > 0)
        ? rawTotalHarga
        : computedTotal;

    final rawStatus = data['status'];
    final status = (rawStatus is String && rawStatus.trim().isNotEmpty)
        ? rawStatus.trim()
        : statusMenunggu;

    DateTime? parsedCreatedAt;
    final rawCreatedAt = data['createdAt'];
    if (rawCreatedAt is Timestamp) {
      parsedCreatedAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is DateTime) {
      parsedCreatedAt = rawCreatedAt;
    } else if (rawCreatedAt is String) {
      parsedCreatedAt = DateTime.tryParse(rawCreatedAt.trim());
    }

    String readOptionalString(String key) {
      final value = data[key];
      return value is String ? value.trim() : '';
    }

    return OrderModel(
      id: id,
      userId: rawUserId.trim(),
      items: parsedItems,
      totalHarga: totalHarga,
      totalPorsi: totalPorsi,
      status: status,
      namaPemesan: readOptionalString('namaPemesan'),
      tipePesanan: readOptionalString('tipePesanan'),
      nomorMeja: readOptionalString('nomorMeja'),
      catatan: readOptionalString('catatan'),
      createdAt: parsedCreatedAt,
    );
  }
}
