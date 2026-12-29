import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_kelompok_keren/models/user_model.dart';

/// Layanan baca real-time koleksi Cloud Firestore `users` untuk Panel Admin.
class UserService {
  UserService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection('users');

  /// Stream real-time seluruh dokumen `users` untuk Dasbor & Kelola Pelanggan.
  ///
  /// Hanya dapat dibaca oleh akun dengan `role == 'admin'` sesuai
  /// `firestore.rules`.
  Stream<List<UserModel>> watchUsers() {
    return _usersRef.snapshots().map((snapshot) {
      final users = <UserModel>[];
      for (final doc in snapshot.docs) {
        final parsed = UserModel.tryFromFirestore(doc);
        if (parsed != null) {
          users.add(parsed);
        }
      }
      users.sort(
        (a, b) => a.nama.toLowerCase().compareTo(b.nama.toLowerCase()),
      );
      return users;
    });
  }

  /// Memetakan error stream Firestore pengguna ke pesan Bahasa Indonesia.
  static String mapErrorMessage(Object error) {
    if (error is FirebaseException) {
      debugPrint(
        'UserService FirebaseException [${error.code}]: ${error.message}',
      );
      switch (error.code) {
        case 'unavailable':
        case 'deadline-exceeded':
          return 'Koneksi jaringan bermasalah atau waktu habis. '
              'Periksa internet Anda lalu coba lagi.';
        case 'permission-denied':
          return 'Akses data pelanggan ditolak oleh aturan keamanan database. '
              'Pastikan Anda login menggunakan akun admin.';
        case 'unauthenticated':
          return 'Sesi Anda telah berakhir. Silakan masuk kembali.';
        default:
          return 'Gagal memuat data pelanggan dari server. Silakan coba lagi.';
      }
    }
    debugPrint('UserService error tak terduga: $error');
    return 'Terjadi kesalahan saat memuat data pelanggan. Silakan coba lagi.';
  }
}
