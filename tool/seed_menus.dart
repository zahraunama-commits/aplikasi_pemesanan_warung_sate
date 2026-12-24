// Skrip seeding terpisah untuk mengisi 8 menu awal Warung Sate Ayam Annie
// ke koleksi Cloud Firestore `menus`.
//
// PENTING:
// - File ini berada di luar folder `lib/` sehingga TIDAK ikut dipaketkan
//   dan TIDAK berjalan otomatis pada build rilis aplikasi utama.
// - Jalankan hanya setelah konfigurasi Firebase selesai
//   (`firebase_core`, `firebase_auth`, `cloud_firestore`, dan `lib/firebase_options.dart`)
//   serta aturan `firestore.rules` sudah diterapkan.
// - Wajib login memakai akun admin (sudah dibuat di Firebase Auth dan memiliki
//   dokumen `users/{uid}` dengan `role: 'admin'`).
//
// Contoh menjalankan (debug only, tanpa menyimpan kredensial di repository):
//   flutter run -t tool/seed_menus.dart `
//     --dart-define=SEED_EMAIL=admin@contoh.com `
//     --dart-define=SEED_PASSWORD=password_admin_anda

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/firebase_options.dart';

/// Daftar 8 menu awal Warung Sate Ayam Annie sesuai skema Bahasa Indonesia.
/// Field `updatedAt` ditambahkan saat penulisan menggunakan server timestamp.
const List<Map<String, dynamic>> initialMenus = [
  {
    'namaMenu': 'Sate Ayam',
    'kategori': 'Utama',
    'harga': 18000,
    'deskripsi': 'Tingkat kematangan, lontong/nasi.',
    'isTersedia': true,
  },
  {
    'namaMenu': 'Sate Kambing',
    'kategori': 'Utama',
    'harga': 25000,
    'deskripsi': 'Tingkat kematangan, pedas/tanpa bawang.',
    'isTersedia': true,
  },
  {
    'namaMenu': 'Ayam Bakar',
    'kategori': 'Utama',
    'harga': 20000,
    'deskripsi': 'Pedas/manis, paha/dada.',
    'isTersedia': true,
  },
  {
    'namaMenu': 'Keripik',
    'kategori': 'Pendamping',
    'harga': 8000,
    'deskripsi': 'Pelengkap makan / camilan.',
    'isTersedia': true,
  },
  {
    'namaMenu': 'Es Teh',
    'kategori': 'Minuman',
    'harga': 5000,
    'deskripsi': 'Gula normal / sedikit / tanpa gula.',
    'isTersedia': true,
  },
  {
    'namaMenu': 'Es Jeruk',
    'kategori': 'Minuman',
    'harga': 8000,
    'deskripsi': 'Gula normal / sedikit.',
    'isTersedia': true,
  },
  {
    'namaMenu': 'Jeruk Hangat',
    'kategori': 'Minuman',
    'harga': 8000,
    'deskripsi': 'Gula normal / sedikit.',
    'isTersedia': true,
  },
  {
    'namaMenu': 'Es Kosong',
    'kategori': 'Minuman',
    'harga': 3000,
    'deskripsi': 'Gelas es batu.',
    'isTersedia': true,
  },
];

/// Hasil proses seeding menu awal.
class SeedResult {
  const SeedResult({required this.added, required this.skipped});

  final int added;
  final int skipped;
}

/// Mengisi 8 menu awal ke koleksi `menus` secara idempoten (tidak menggandakan
/// menu jika `namaMenu` sudah ada). Menggunakan Auto ID sesuai rancangan.
///
/// Melempar [StateError] jika dijalankan pada build rilis atau belum login.
Future<SeedResult> seedInitialMenus({
  FirebaseFirestore? firestore,
  FirebaseAuth? auth,
}) async {
  if (kReleaseMode) {
    throw StateError('Seeding menu awal dilarang dijalankan pada build rilis.');
  }

  final firebaseAuth = auth ?? FirebaseAuth.instance;
  if (firebaseAuth.currentUser == null) {
    throw StateError(
      'Pengguna belum login. Login sebagai admin terlebih dahulu sebelum seeding.',
    );
  }

  final db = firestore ?? FirebaseFirestore.instance;
  final menusRef = db.collection('menus');

  var added = 0;
  var skipped = 0;

  for (final menu in initialMenus) {
    final existing = await menusRef
        .where('namaMenu', isEqualTo: menu['namaMenu'])
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      skipped++;
      continue;
    }

    await menusRef.add({
      'namaMenu': menu['namaMenu'] as String,
      'kategori': menu['kategori'] as String,
      'harga': menu['harga'] as int,
      'deskripsi': menu['deskripsi'] as String,
      'isTersedia': menu['isTersedia'] as bool,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    added++;
  }

  return SeedResult(added: added, skipped: skipped);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kReleaseMode) {
    debugPrint('Seeding menu awal dibatalkan: tidak boleh jalan di build rilis.');
    return;
  }

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const _SeedApp());
}

class _SeedApp extends StatefulWidget {
  const _SeedApp();

  @override
  State<_SeedApp> createState() => _SeedAppState();
}

class _SeedAppState extends State<_SeedApp> {
  static const String _seedEmail = String.fromEnvironment('SEED_EMAIL');
  static const String _seedPassword = String.fromEnvironment('SEED_PASSWORD');

  bool _isLoading = true;
  String _message = 'Menjalankan seeding 8 menu awal...';
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    _runSeed();
  }

  Future<void> _runSeed() async {
    final auth = FirebaseAuth.instance;
    var signedInHere = false;

    try {
      if (auth.currentUser == null) {
        if (_seedEmail.isEmpty || _seedPassword.isEmpty) {
          throw StateError(
            'Kredensial admin belum diberikan.\n'
            'Jalankan ulang dengan --dart-define=SEED_EMAIL=... '
            '--dart-define=SEED_PASSWORD=...',
          );
        }

        await auth.signInWithEmailAndPassword(
          email: _seedEmail,
          password: _seedPassword,
        );
        signedInHere = true;
      }

      final result = await seedInitialMenus(auth: auth);
      final summary =
          'Seeding selesai. Ditambahkan: ${result.added}, Dilewati (sudah ada): ${result.skipped}.';
      debugPrint(summary);

      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isError = false;
        _message = summary;
      });
    } on FirebaseAuthException catch (e) {
      debugPrint('Error Firebase Auth saat seeding: ${e.code} - ${e.message}');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isError = true;
        _message = 'Gagal login admin (${e.code}): ${e.message ?? 'Terjadi kesalahan.'}';
      });
    } on FirebaseException catch (e) {
      debugPrint('Error Firestore saat seeding: ${e.code} - ${e.message}');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isError = true;
        _message =
            'Gagal menulis ke Firestore (${e.code}): ${e.message ?? 'Pastikan akun memiliki role admin.'}';
      });
    } catch (e) {
      debugPrint('Error saat seeding: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isError = true;
        _message = 'Gagal seeding: $e';
      });
    } finally {
      if (signedInHere) {
        await auth.signOut();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_isLoading) ...[
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                ],
                Text(
                  _message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _isError ? Colors.redAccent : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
