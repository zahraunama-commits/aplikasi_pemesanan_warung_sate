import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_kelompok_keren/models/order_model.dart';

/// Exception terkontrol untuk menampilkan pesan error pesanan dalam
/// Bahasa Indonesia yang jelas di Panel Admin.
class OrderFailure implements Exception {
  const OrderFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

/// Layanan real-time & pembaruan status koleksi Cloud Firestore `orders`.
class OrderService {
  OrderService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static const Duration _networkTimeout = Duration(seconds: 15);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _ordersRef =>
      _firestore.collection('orders');

  /// Stream real-time seluruh dokumen `orders` untuk Panel Admin.
  ///
  /// Pengurutan dilakukan di sisi klien agar tetap aman meskipun ada dokumen
  /// lama tanpa `createdAt` dan tidak membutuhkan composite index tambahan.
  Stream<List<OrderModel>> watchOrders() {
    return _ordersRef.snapshots().map((snapshot) {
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

  /// Memperbarui HANYA field `status` pada dokumen `orders/{orderId}`
  /// sesuai `firestore.rules` (`affectedKeys().hasOnly(['status'])`).
  Future<void> updateOrderStatus({
    required String orderId,
    required String status,
  }) async {
    if (!OrderModel.isWritableStatus(status)) {
      throw OrderFailure(
        'Status "$status" tidak diizinkan oleh aturan database. '
        'Gunakan Menunggu, Diproses, Selesai, atau Dibatalkan.',
        code: 'invalid-status',
      );
    }

    try {
      await _ordersRef
          .doc(orderId)
          .update({'status': status})
          .timeout(_networkTimeout);
    } on FirebaseException catch (e) {
      throw OrderFailure(mapErrorMessage(e), code: e.code);
    } on TimeoutException {
      throw const OrderFailure(
        'Koneksi jaringan bermasalah atau waktu habis. '
        'Periksa internet Anda lalu coba lagi.',
        code: 'timeout',
      );
    } catch (e) {
      debugPrint('OrderService error saat update status $orderId: $e');
      throw const OrderFailure(
        'Gagal memperbarui status pesanan. Silakan coba lagi.',
      );
    }
  }

  /// Memetakan error Firestore pesanan ke pesan Bahasa Indonesia.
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
              'Pastikan Anda login menggunakan akun admin.';
        case 'unauthenticated':
          return 'Sesi Anda telah berakhir. Silakan masuk kembali.';
        case 'not-found':
          return 'Dokumen pesanan tidak ditemukan atau sudah berubah.';
        default:
          return 'Gagal memuat atau memperbarui pesanan. Silakan coba lagi.';
      }
    }
    debugPrint('OrderService error tak terduga: $error');
    return 'Terjadi kesalahan saat memproses data pesanan. Silakan coba lagi.';
  }
}
