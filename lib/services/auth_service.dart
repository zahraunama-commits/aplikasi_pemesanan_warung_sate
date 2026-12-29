import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_kelompok_keren/models/user_model.dart';

/// Exception terkontrol untuk menampilkan pesan error Bahasa Indonesia ke UI.
class AuthFailure implements Exception {
  const AuthFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

/// Layanan autentikasi Firebase Auth dan pembacaan/penulisan awal `users/{uid}`.
class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  static const Duration _networkTimeout = Duration(seconds: 15);

  /// Pola validasi email diselaraskan dengan `firestore.rules`.
  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  /// Menandai proses pembuatan akun + dokumen profil sedang berlangsung agar
  /// `AuthGate` menunggu sampai dokumen `users/{uid}` selesai ditulis.
  final ValueNotifier<bool> isCreatingProfile = ValueNotifier<bool>(false);

  /// Menandai proses verifikasi login & `role` sedang berlangsung agar
  /// `AuthGate` tetap menahan `LoginPage` (tidak memunculkan dashboard yang
  /// salah sesaat maupun menghilangkan pesan error bila `role` tidak cocok).
  final ValueNotifier<bool> isVerifyingLogin = ValueNotifier<bool>(false);

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection('users');

  // ---------------------------------------------------------------------------
  // Validasi Input (selaras dengan rancangan PDF & firestore.rules)
  // ---------------------------------------------------------------------------

  static String? validateNama(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nama wajib diisi.';
    }
    if (trimmed.length > 100) {
      return 'Nama maksimal 100 karakter.';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Email wajib diisi.';
    }
    if (trimmed.length < 3 ||
        trimmed.length > 254 ||
        !_emailRegex.hasMatch(trimmed)) {
      return 'Format email tidak valid.';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Password wajib diisi.';
    }
    if (raw.length < 6) {
      return 'Password minimal 6 karakter.';
    }
    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Konfirmasi password wajib diisi.';
    }
    if (raw != password) {
      return 'Password tidak cocok.';
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Operasi Autentikasi & Profil Pengguna
  // ---------------------------------------------------------------------------

  /// Login dengan Email & Password lalu mengambil profil `users/{uid}`.
  ///
  /// Jika [expectedRole] diberikan (`'customer'` atau `'admin'`) dan tidak
  /// sesuai dengan `role` akun di Firestore, sesi akan langsung dibatalkan
  /// (`signOut`) dan [AuthFailure] dilempar dengan pesan yang sesuai.
  Future<UserModel> signInWithEmailAndPassword({
    required String email,
    required String password,
    String? expectedRole,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    final emailError = validateEmail(normalizedEmail);
    if (emailError != null) {
      throw AuthFailure(emailError, code: 'invalid-email');
    }
    final passwordError = validatePassword(password);
    if (passwordError != null) {
      throw AuthFailure(passwordError, code: 'invalid-password');
    }

    if (expectedRole != null) {
      isVerifyingLogin.value = true;
    }

    try {
      final credential = await _auth
          .signInWithEmailAndPassword(
            email: normalizedEmail,
            password: password,
          )
          .timeout(_networkTimeout);

      final user = credential.user;
      if (user == null) {
        throw const AuthFailure(
          'Gagal memperoleh sesi pengguna. Silakan coba lagi.',
          code: 'missing-user',
        );
      }

      final profile = await getUserProfile(user.uid);
      if (expectedRole != null && profile.role != expectedRole) {
        try {
          await _auth.signOut().timeout(_networkTimeout);
        } catch (signOutError) {
          debugPrint('Gagal membatalkan sesi mismatch role: $signOutError');
        }

        if (expectedRole == UserModel.roleCustomer && profile.isAdmin) {
          throw const AuthFailure(
            'Akun ini adalah akun Admin. Silakan masuk melalui tab Login Admin.',
            code: 'role-mismatch-admin',
          );
        }
        if (expectedRole == UserModel.roleAdmin && profile.isCustomer) {
          throw const AuthFailure(
            'Akun ini adalah akun Pelanggan. Silakan masuk melalui tab Login Pelanggan.',
            code: 'role-mismatch-customer',
          );
        }
        throw const AuthFailure(
          'Peran akun tidak sesuai dengan mode login yang dipilih.',
          code: 'role-mismatch',
        );
      }

      return profile;
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw _mapAuthException(e);
    } on FirebaseException catch (e) {
      throw _mapFirestoreException(e);
    } on TimeoutException {
      throw const AuthFailure(
        'Koneksi jaringan bermasalah atau waktu habis. Periksa internet Anda lalu coba lagi.',
        code: 'timeout',
      );
    } catch (e) {
      debugPrint('Error tak terduga saat login: $e');
      throw const AuthFailure('Terjadi kesalahan. Silakan coba lagi.');
    } finally {
      if (expectedRole != null) {
        isVerifyingLogin.value = false;
      }
    }
  }

  /// Registrasi akun pelanggan baru (`role: 'customer'`) di Firebase Auth
  /// dan menyimpan dokumen profilnya di Firestore `users/{uid}`.
  Future<UserModel> registerCustomer({
    required String nama,
    required String email,
    required String password,
  }) async {
    final trimmedNama = nama.trim();
    final normalizedEmail = email.trim().toLowerCase();

    final namaError = validateNama(trimmedNama);
    if (namaError != null) {
      throw AuthFailure(namaError, code: 'invalid-nama');
    }
    final emailError = validateEmail(normalizedEmail);
    if (emailError != null) {
      throw AuthFailure(emailError, code: 'invalid-email');
    }
    final passwordError = validatePassword(password);
    if (passwordError != null) {
      throw AuthFailure(passwordError, code: 'invalid-password');
    }

    isCreatingProfile.value = true;
    User? createdUser;

    try {
      final credential = await _auth
          .createUserWithEmailAndPassword(
            email: normalizedEmail,
            password: password,
          )
          .timeout(_networkTimeout);

      createdUser = credential.user;
      if (createdUser == null) {
        throw const AuthFailure(
          'Gagal membuat akun baru. Silakan coba lagi.',
          code: 'missing-user',
        );
      }

      final newUser = UserModel(
        uid: createdUser.uid,
        nama: trimmedNama,
        email: normalizedEmail,
        role: UserModel.roleCustomer,
      );

      try {
        await _usersRef
            .doc(createdUser.uid)
            .set(newUser.toCreateMap())
            .timeout(_networkTimeout);
      } catch (profileError) {
        debugPrint(
          'Gagal menulis dokumen users/${createdUser.uid}: $profileError',
        );

        // Hindari akun Auth yatim tanpa dokumen profil.
        var rolledBack = false;
        try {
          await createdUser.delete().timeout(_networkTimeout);
          rolledBack = true;
        } catch (rollbackError) {
          debugPrint('Gagal rollback akun Auth: $rollbackError');
          try {
            await _auth.signOut().timeout(_networkTimeout);
          } catch (_) {}
        }

        final mapped = _mapAnyException(profileError);
        if (!rolledBack) {
          throw AuthFailure(
            'Akun berhasil dibuat, namun gagal menyimpan profil (${mapped.message}). '
            'Periksa koneksi lalu hubungi admin.',
            code: mapped.code ?? 'profile-write-failed',
          );
        }
        throw mapped;
      }

      return newUser;
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw _mapAuthException(e);
    } on FirebaseException catch (e) {
      throw _mapFirestoreException(e);
    } on TimeoutException {
      throw const AuthFailure(
        'Koneksi jaringan bermasalah atau waktu habis. Periksa internet Anda lalu coba lagi.',
        code: 'timeout',
      );
    } catch (e) {
      debugPrint('Error tak terduga saat registrasi: $e');
      throw const AuthFailure('Terjadi kesalahan. Silakan coba lagi.');
    } finally {
      isCreatingProfile.value = false;
    }
  }

  /// Membaca dokumen `users/{uid}` untuk menentukan role pengguna.
  Future<UserModel> getUserProfile(String uid) async {
    try {
      final doc = await _usersRef.doc(uid).get().timeout(_networkTimeout);

      if (!doc.exists) {
        throw const AuthFailure(
          'Profil akun belum lengkap atau peran tidak dikenali. '
          'Silakan coba muat ulang atau hubungi admin.',
          code: 'profile-not-found',
        );
      }

      return UserModel.fromFirestore(doc);
    } on AuthFailure {
      rethrow;
    } on FormatException catch (e) {
      debugPrint('Data profil tidak valid untuk $uid: $e');
      throw const AuthFailure(
        'Profil akun belum lengkap atau peran tidak dikenali. '
        'Silakan coba muat ulang atau hubungi admin.',
        code: 'invalid-profile',
      );
    } on FirebaseException catch (e) {
      throw _mapFirestoreException(e);
    } on TimeoutException {
      throw const AuthFailure(
        'Koneksi jaringan bermasalah atau waktu habis. Periksa internet Anda lalu coba lagi.',
        code: 'timeout',
      );
    } catch (e) {
      debugPrint('Error tak terduga saat membaca profil $uid: $e');
      throw const AuthFailure('Terjadi kesalahan saat memuat profil akun.');
    }
  }

  /// Keluar dari sesi Firebase Auth saat ini.
  Future<void> signOut() async {
    try {
      await _auth.signOut().timeout(_networkTimeout);
    } on FirebaseAuthException catch (e) {
      throw _mapAuthException(e);
    } on TimeoutException {
      throw const AuthFailure(
        'Koneksi jaringan bermasalah atau waktu habis. Periksa internet Anda lalu coba lagi.',
        code: 'timeout',
      );
    } catch (e) {
      debugPrint('Error tak terduga saat logout: $e');
      throw const AuthFailure('Gagal keluar dari akun. Silakan coba lagi.');
    }
  }

  void dispose() {
    isCreatingProfile.dispose();
    isVerifyingLogin.dispose();
  }

  // ---------------------------------------------------------------------------
  // Pemetaan Error ke Pesan Bahasa Indonesia
  // ---------------------------------------------------------------------------

  AuthFailure _mapAnyException(Object error) {
    if (error is AuthFailure) return error;
    if (error is FirebaseAuthException) return _mapAuthException(error);
    if (error is FirebaseException) return _mapFirestoreException(error);
    if (error is TimeoutException) {
      return const AuthFailure(
        'Koneksi jaringan bermasalah atau waktu habis. Periksa internet Anda lalu coba lagi.',
        code: 'timeout',
      );
    }
    return const AuthFailure('Terjadi kesalahan. Silakan coba lagi.');
  }

  AuthFailure _mapAuthException(FirebaseAuthException e) {
    debugPrint('FirebaseAuthException [${e.code}]: ${e.message}');
    switch (e.code) {
      case 'invalid-email':
        return AuthFailure('Format email tidak valid.', code: e.code);
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return AuthFailure('Email atau password salah.', code: e.code);
      case 'user-disabled':
        return AuthFailure(
          'Akun ini telah dinonaktifkan. Hubungi admin.',
          code: e.code,
        );
      case 'email-already-in-use':
        return AuthFailure(
          'Email sudah terdaftar. Silakan gunakan email lain atau masuk.',
          code: e.code,
        );
      case 'weak-password':
        return AuthFailure(
          'Password terlalu lemah (minimal 6 karakter).',
          code: e.code,
        );
      case 'too-many-requests':
        return AuthFailure(
          'Terlalu banyak percobaan. Tunggu beberapa saat lalu coba lagi.',
          code: e.code,
        );
      case 'network-request-failed':
        return AuthFailure(
          'Koneksi jaringan bermasalah atau waktu habis. Periksa internet Anda lalu coba lagi.',
          code: e.code,
        );
      default:
        return AuthFailure(
          'Terjadi kesalahan autentikasi. Silakan coba lagi.',
          code: e.code,
        );
    }
  }

  AuthFailure _mapFirestoreException(FirebaseException e) {
    debugPrint('FirebaseException [${e.code}]: ${e.message}');
    switch (e.code) {
      case 'unavailable':
      case 'deadline-exceeded':
        return AuthFailure(
          'Koneksi jaringan bermasalah atau waktu habis. Periksa internet Anda lalu coba lagi.',
          code: e.code,
        );
      case 'permission-denied':
        return AuthFailure(
          'Akses ditolak oleh aturan keamanan database. Pastikan konfigurasi aturan dan akun sudah sesuai.',
          code: e.code,
        );
      default:
        return AuthFailure(
          'Gagal terhubung ke database. Silakan coba lagi.',
          code: e.code,
        );
    }
  }
}
