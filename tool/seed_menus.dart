// Skrip seeding terpisah untuk mengisi 8 menu awal Warung Sate Ayam Annie
// ke koleksi Cloud Firestore `menus` (proyek: tugaskelompokverzan).
//
// PENTING:
// - File ini berada di luar folder `lib/` sehingga TIDAK ikut dipaketkan
//   dan TIDAK berjalan otomatis pada build rilis aplikasi utama.
// - Jalankan hanya setelah konfigurasi Firebase selesai dan aturan
//   `firestore.rules` sudah di-deploy ke project `tugaskelompokverzan`.
// - Wajib login memakai akun admin (dokumen `users/{uid}` dengan
//   `role: 'admin'`).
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

/// Daftar 8 menu awal Warung Sate Ayam Annie sesuai skema koleksi `menus`:
/// `name`, `description`, `price`, `category`, `isPopular`, `isRecommended`,
/// `rating`, `reviewCount`, `isAvailable`, `imageUrl`.
///
/// Catatan:
/// - `imageUrl` dikosongkan (`''`) agar UI otomatis memakai ikon kategori yang
///   rapi sampai URL foto asli (Firebase Storage / HTTPS) diunggah.
const List<Map<String, dynamic>> initialMenus = [
  {
    'name': 'Sate Ayam Annie',
    'description':
        '10 tusuk sate ayam pilihan dibakar arang dengan bumbu kacang khas '
        'Warung Sate Ayam Annie, taburan bawang goreng, dan kecap manis.',
    'price': 28000,
    'category': 'Utama',
    'isPopular': true,
    'isRecommended': true,
    'rating': 4.9,
    'reviewCount': 245,
    'isAvailable': true,
    'imageUrl': '',
  },
  {
    'name': 'Sate Kambing',
    'description':
        '10 tusuk sate kambing empuk tidak prengus, disajikan dengan bumbu '
        'kecap pedas, irisan bawang merah, dan cabai rawit segar.',
    'price': 42000,
    'category': 'Utama',
    'isPopular': true,
    'isRecommended': true,
    'rating': 4.8,
    'reviewCount': 186,
    'isAvailable': true,
    'imageUrl': '',
  },
  {
    'name': 'Gule Kambing',
    'description':
        'Kuah santan rempah gurih khas Warung Sate Ayam Annie dengan potongan '
        'daging kambing empuk dan taburan bawang goreng.',
    'price': 35000,
    'category': 'Utama',
    'isPopular': true,
    'isRecommended': false,
    'rating': 4.8,
    'reviewCount': 142,
    'isAvailable': true,
    'imageUrl': '',
  },
  {
    'name': 'Ayam Bakar Annie',
    'description':
        'Ayam bakar bumbu manis gurih racikan Warung Sate Ayam Annie dengan '
        'sambal terasi dan lalapan segar.',
    'price': 25000,
    'category': 'Utama',
    'isPopular': false,
    'isRecommended': true,
    'rating': 4.7,
    'reviewCount': 118,
    'isAvailable': true,
    'imageUrl': '',
  },
  {
    'name': 'Nasi Putih',
    'description': 'Nasi putih pulen hangat sebagai pendamping sate dan gule.',
    'price': 6000,
    'category': 'Pendamping',
    'isPopular': false,
    'isRecommended': true,
    'rating': 4.6,
    'reviewCount': 120,
    'isAvailable': true,
    'imageUrl': '',
  },
  {
    'name': 'Lontong',
    'description':
        'Potongan lontong lembut padat khas pendamping Sate Ayam Annie.',
    'price': 7000,
    'category': 'Pendamping',
    'isPopular': false,
    'isRecommended': true,
    'rating': 4.7,
    'reviewCount': 98,
    'isAvailable': true,
    'imageUrl': '',
  },
  {
    'name': 'Es Teh Manis',
    'description':
        'Teh seduh segar dengan es batu dan tingkat manis pas penghilang dahaga.',
    'price': 5000,
    'category': 'Minuman',
    'isPopular': true,
    'isRecommended': false,
    'rating': 4.7,
    'reviewCount': 310,
    'isAvailable': true,
    'imageUrl': '',
  },
  {
    'name': 'Es Jeruk Segar',
    'description':
        'Perasan jeruk asli dingin manis segar, cocok menemani hidangan bakaran.',
    'price': 8000,
    'category': 'Minuman',
    'isPopular': false,
    'isRecommended': true,
    'rating': 4.7,
    'reviewCount': 89,
    'isAvailable': true,
    'imageUrl': '',
  },
];

/// Hasil proses seeding menu awal.
class SeedResult {
  const SeedResult({required this.added, required this.skipped});

  final int added;
  final int skipped;
}

/// Mengisi 8 menu awal ke koleksi `menus` secara idempoten (tidak menggandakan
/// menu jika dokumen dengan `name` atau `namaMenu` yang sama sudah ada).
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
    final menuName = menu['name'] as String;
    final existingByName = await menusRef
        .where('name', isEqualTo: menuName)
        .limit(1)
        .get();

    if (existingByName.docs.isNotEmpty) {
      skipped++;
      continue;
    }

    final existingByLegacyName = await menusRef
        .where('namaMenu', isEqualTo: menuName)
        .limit(1)
        .get();

    if (existingByLegacyName.docs.isNotEmpty) {
      skipped++;
      continue;
    }

    await menusRef.add({
      'name': menuName,
      'description': menu['description'] as String,
      'price': menu['price'] as int,
      'category': menu['category'] as String,
      'isPopular': menu['isPopular'] as bool,
      'isRecommended': menu['isRecommended'] as bool,
      'rating': (menu['rating'] as num).toDouble(),
      'reviewCount': menu['reviewCount'] as int,
      'isAvailable': menu['isAvailable'] as bool,
      'imageUrl': menu['imageUrl'] as String,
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
  String _message = 'Menjalankan seeding 8 menu awal Warung Sate Ayam Annie...';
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
        _message =
            'Gagal login admin (${e.code}): ${e.message ?? 'Terjadi kesalahan.'}';
      });
    } on FirebaseException catch (e) {
      debugPrint('Error Firestore saat seeding: ${e.code} - ${e.message}');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isError = true;
        _message =
            'Gagal menulis ke Firestore (${e.code}): ${e.message ?? 'Pastikan akun memiliki role admin dan firestore.rules sudah di-deploy.'}';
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
