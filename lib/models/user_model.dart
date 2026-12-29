import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Model data pengguna untuk koleksi Cloud Firestore `users/{uid}`.
class UserModel {
  const UserModel({
    required this.uid,
    required this.nama,
    required this.email,
    required this.role,
    this.createdAt,
  });

  static const String roleCustomer = 'customer';
  static const String roleAdmin = 'admin';

  final String uid;
  final String nama;
  final String email;
  final String role;
  final DateTime? createdAt;

  bool get isAdmin => role == roleAdmin;
  bool get isCustomer => role == roleCustomer;

  /// Memastikan nilai `role` hanya berupa `'customer'` atau `'admin'`.
  static bool isValidRole(String? value) {
    return value == roleCustomer || value == roleAdmin;
  }

  /// Membaca dokumen `users/{uid}` secara aman agar 1 dokumen rusak tidak
  /// mematahkan daftar pelanggan pada Panel Admin.
  static UserModel? tryFromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    try {
      return UserModel.fromFirestore(doc);
    } on FormatException catch (e) {
      debugPrint('Dokumen users/${doc.id} dilewati (format tidak valid): $e');
      return null;
    }
  }

  /// Membaca dokumen `users/{uid}` dari Firestore secara ketat.
  /// Melempar [FormatException] jika data tidak lengkap atau `role` tidak valid.
  factory UserModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    if (data == null) {
      throw const FormatException('Dokumen profil pengguna kosong.');
    }

    final nama = data['nama'];
    final email = data['email'];
    final role = data['role'];
    final rawCreatedAt = data['createdAt'];

    if (nama is! String || nama.trim().isEmpty) {
      throw const FormatException('Field nama pengguna tidak valid.');
    }
    if (email is! String || email.trim().isEmpty) {
      throw const FormatException('Field email pengguna tidak valid.');
    }
    if (role is! String || !isValidRole(role)) {
      throw const FormatException('Role pengguna tidak dikenali.');
    }

    DateTime? parsedCreatedAt;
    if (rawCreatedAt is Timestamp) {
      parsedCreatedAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt != null) {
      throw const FormatException('Field createdAt tidak valid.');
    }

    return UserModel(
      uid: doc.id,
      nama: nama.trim(),
      email: email.trim().toLowerCase(),
      role: role,
      createdAt: parsedCreatedAt,
    );
  }

  /// Menghasilkan map untuk pembuatan dokumen baru di `users/{uid}`.
  ///
  /// - `role` selalu ditetapkan `'customer'` sesuai `firestore.rules`.
  /// - `createdAt` memakai [FieldValue.serverTimestamp] agar lolos
  ///   validasi `== request.time`.
  Map<String, dynamic> toCreateMap() {
    return {
      'nama': nama.trim(),
      'email': email.trim().toLowerCase(),
      'role': roleCustomer,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
