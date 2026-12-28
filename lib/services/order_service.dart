import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_kelompok_keren/models/cart_item_model.dart';
import 'package:flutter_kelompok_keren/models/order_model.dart';

/// Exception terkontrol untuk menampilkan pesan error pesanan dalam
/// Bahasa Indonesia yang jelas ke UI.
class OrderFailure implements Exception {
  const OrderFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

/// Layanan baca/tulis Cloud Firestore untuk koleksi `orders`.
class OrderService {
  OrderService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  static const Duration _networkTimeout = Duration(seconds: 15);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _ordersRef =>
      _firestore.collection('orders');

  /// Membuat dokumen pesanan baru di koleksi `orders` dengan field:
  /// `userId`, `items`, `totalHarga`, `totalPorsi`, `status: 'menunggu'`,
  /// dan `createdAt: FieldValue.serverTimestamp()`.
  Future<OrderModel> createOrder({
    required String userId,
    required List<CartItemModel> cartItems,
    String namaPemesan = '',
    String tipePesanan = OrderModel.tipeTakeAway,
    String nomorMeja = '',
    String catatan = '',
  }) async {
    final trimmedUserId = userId.trim();
    final trimmedName = namaPemesan.trim();
    final trimmedTipe = tipePesanan.trim();
    final trimmedMeja = nomorMeja.trim();
    final trimmedCatatan = catatan.trim();

    if (trimmedUserId.isEmpty) {
      throw const OrderFailure(
        'Sesi pengguna tidak ditemukan. Silakan masuk kembali.',
        code: 'unauthenticated',
      );
    }

    if (cartItems.isEmpty) {
      throw const OrderFailure(
        'Keranjang masih kosong. Pilih menu terlebih dahulu.',
        code: 'empty-cart',
      );
    }

    if (trimmedTipe == OrderModel.tipeDineIn && trimmedMeja.isEmpty) {
      throw const OrderFailure(
        'Nomor meja wajib diisi untuk pesanan Dine-in.',
        code: 'missing-table',
      );
    }

    if (trimmedCatatan.length > 500) {
      throw const OrderFailure(
        'Catatan maksimal 500 karakter.',
        code: 'invalid-note',
      );
    }

    final orderItems =
        cartItems.map(OrderItemModel.fromCartItem).toList(growable: false);
    final totalPorsi = orderItems.fold<int>(0, (acc, item) => acc + item.qty);
    final totalHarga =
        orderItems.fold<double>(0, (acc, item) => acc + item.subtotal);

    final docRef = _ordersRef.doc();
    final order = OrderModel(
      id: docRef.id,
      userId: trimmedUserId,
      items: orderItems,
      totalHarga: totalHarga,
      totalPorsi: totalPorsi,
      status: OrderModel.statusMenunggu,
      namaPemesan: trimmedName,
      tipePesanan: trimmedTipe,
      nomorMeja: trimmedMeja,
      catatan: trimmedCatatan,
    );

    try {
      await docRef.set(order.toCreateMap()).timeout(_networkTimeout);
      return order.copyWith(createdAt: DateTime.now());
    } on FirebaseException catch (e) {
      throw OrderFailure(mapErrorMessage(e), code: e.code);
    } on TimeoutException {
      throw const OrderFailure(
        'Koneksi jaringan bermasalah atau waktu habis. '
        'Periksa internet Anda lalu coba lagi.',
        code: 'timeout',
      );
    } catch (e) {
      debugPrint('OrderService error saat membuat pesanan: $e');
      throw const OrderFailure(
        'Gagal menyimpan pesanan. Silakan coba lagi.',
      );
    }
  }

  /// Stream real-time seluruh pesanan milik [userId], diurutkan dari terbaru.
  ///
  /// Pengurutan dilakukan di client agar query `.where('userId', isEqualTo: ...)`
  /// tidak membutuhkan composite index Firestore tambahan.
  Stream<List<OrderModel>> watchUserOrders(String userId) {
    return _ordersRef
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final orders = <OrderModel>[];
      for (final doc in snapshot.docs) {
        final parsed = OrderModel.tryFromFirestore(doc);
        if (parsed != null) {
          orders.add(parsed);
        }
      }
      orders.sort(OrderModel.compareNewestFirst);
      return orders;
    });
  }

  /// Memetakan error Firestore / stream menjadi pesan Bahasa Indonesia.
  static String mapErrorMessage(Object error) {
    if (error is OrderFailure) {
      return error.message;
    }
    if (error is FirebaseException) {
      debugPrint(
        'OrderService FirebaseException [${error.code}]: ${error.message}',
      );
      switch (error.code) {
        case 'unavailable':
        case 'deadline-exceeded':
          return 'Koneksi jaringan bermasalah atau waktu habis. '
              'Periksa internet Anda lalu coba lagi.';
        case 'permission-denied':
          return 'Akses pesanan ditolak oleh aturan keamanan database. '
              'Pastikan firestore.rules terbaru sudah di-deploy ke Firebase.';
        case 'unauthenticated':
          return 'Sesi Anda telah berakhir. Silakan masuk kembali.';
        default:
          return 'Gagal memproses data pesanan di server. Silakan coba lagi.';
      }
    }
    debugPrint('OrderService error tak terduga: $error');
    return 'Terjadi kesalahan saat memproses pesanan. Silakan coba lagi.';
  }
}
