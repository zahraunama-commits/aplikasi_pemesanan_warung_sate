// Helper audit, seed, dan update aman (TANPA menghapus data yang sudah ada)
// untuk 8 menu awal Warung Sate Ayam Annie pada koleksi Firestore `menus`
// (proyek: tugaskelompokverzan).
//
// FITUR UTAMA:
// 1. Audit koleksi `menus` live:
//    - Menampilkan dokumen mana yang ada, tidak valid (FormatException), dan
//      mana dari 8 menu awal yang belum ada.
//    - Menampilkan status `isPopular` & `isRecommended` setiap dokumen.
// 2. Tambah & update aman (TANPA memanggil delete()):
//    - Menambahkan menu yang belum ada dari 8 menu awal.
//    - Untuk menu yang sudah ada: mempertahankan nilai `name`/`namaMenu`,
//      `description`/`deskripsi`, `price`/`harga`, `category`/`kategori`,
//      `isAvailable`/`isTersedia`, `rating`, `reviewCount`, dan `imageUrl`
//      yang sudah tersimpan, lalu melengkapi/menandai `isPopular` dan
//      `isRecommended` + `updatedAt: FieldValue.serverTimestamp()`.
//    - Dokumen lain di luar 8 menu awal (mis. Gule Kambing, Nasi Putih,
//      Lontong) TIDAK diubah dan TIDAK dihapus.
//
// PENTING:
// - Berada di luar `lib/` sehingga TIDAK ikut dipaketkan pada build rilis.
// - Wajib dijalankan dengan akun admin (`users/{uid}` dengan `role: 'admin'`)
//   setelah `firestore.rules` terbaru di-deploy ke `tugaskelompokverzan`.
// - Default mode tampilan adalah pratinjau (DRY RUN); tidak ada penulisan ke
//   Firestore sampai tombol "Terapkan Tambah & Update Aman" ditekan (atau
//   `--dart-define=AUTO_APPLY=true` diberikan).
//
// Cara menjalankan (debug only):
//   flutter run -t tool/sync_initial_menus.dart `
//     --dart-define=SEED_EMAIL=admin@contoh.com `
//     --dart-define=SEED_PASSWORD=password_admin_anda

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/firebase_options.dart';
import 'package:flutter_kelompok_keren/models/menu_model.dart';

/// 8 menu awal Warung Sate Ayam Annie beserta penandaan awal Populer dan
/// Rekomendasi untuk halaman Beranda.
const List<Map<String, dynamic>> baselineEightMenus = [
  {
    'name': 'Sate Ayam',
    'description': 'Tingkat kematangan, lontong/nasi.',
    'price': 18000,
    'category': MenuModel.kategoriUtama,
    'isPopular': true,
    'isRecommended': true,
    'rating': 4.9,
    'reviewCount': 245,
    'isAvailable': true,
    'imageUrl': '',
  },
  {
    'name': 'Sate Kambing',
    'description': 'Tingkat kematangan, pedas/tanpa bawang.',
    'price': 25000,
    'category': MenuModel.kategoriUtama,
    'isPopular': true,
    'isRecommended': false,
    'rating': 4.8,
    'reviewCount': 186,
    'isAvailable': true,
    'imageUrl': '',
  },
  {
    'name': 'Ayam Bakar',
    'description': 'Pedas/manis, paha/dada.',
    'price': 20000,
    'category': MenuModel.kategoriUtama,
    'isPopular': true,
    'isRecommended': true,
    'rating': 4.8,
    'reviewCount': 142,
    'isAvailable': true,
    'imageUrl': '',
  },
  {
    'name': 'Keripik',
    'description': 'Pelengkap makan / camilan.',
    'price': 8000,
    'category': MenuModel.kategoriPendamping,
    'isPopular': false,
    'isRecommended': true,
    'rating': 4.6,
    'reviewCount': 94,
    'isAvailable': true,
    'imageUrl': '',
  },
  {
    'name': 'Es Teh',
    'description': 'Gula normal / sedikit / tanpa gula.',
    'price': 5000,
    'category': MenuModel.kategoriMinuman,
    'isPopular': true,
    'isRecommended': false,
    'rating': 4.7,
    'reviewCount': 310,
    'isAvailable': true,
    'imageUrl': '',
  },
  {
    'name': 'Es Jeruk',
    'description': 'Gula normal / sedikit.',
    'price': 8000,
    'category': MenuModel.kategoriMinuman,
    'isPopular': false,
    'isRecommended': true,
    'rating': 4.7,
    'reviewCount': 89,
    'isAvailable': true,
    'imageUrl': '',
  },
  {
    'name': 'Jeruk Hangat',
    'description': 'Gula normal / sedikit.',
    'price': 8000,
    'category': MenuModel.kategoriMinuman,
    'isPopular': false,
    'isRecommended': false,
    'rating': 4.6,
    'reviewCount': 62,
    'isAvailable': true,
    'imageUrl': '',
  },
  {
    'name': 'Es Kosong',
    'description': 'Gelas es batu.',
    'price': 3000,
    'category': MenuModel.kategoriMinuman,
    'isPopular': false,
    'isRecommended': false,
    'rating': 4.5,
    'reviewCount': 41,
    'isAvailable': true,
    'imageUrl': '',
  },
];

/// Normalisasi nama menu untuk pencocokan idempoten (case-insensitive & trim).
String normalizeMenuKey(String name) =>
    name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

enum SyncActionType { create, update, skipAlreadyComplete }

class ExistingMenuDoc {
  const ExistingMenuDoc({required this.id, required this.data});

  final String id;
  final Map<String, dynamic> data;

  String? get rawName {
    final value = data['name'] ?? data['namaMenu'];
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return null;
  }

  bool get hasLegacyKeys =>
      data.containsKey('namaMenu') ||
      data.containsKey('kategori') ||
      data.containsKey('harga') ||
      data.containsKey('deskripsi') ||
      data.containsKey('isTersedia');

  bool get hasAllV2Keys =>
      data.containsKey('name') &&
      data.containsKey('description') &&
      data.containsKey('price') &&
      data.containsKey('category') &&
      data.containsKey('isPopular') &&
      data.containsKey('isRecommended') &&
      data.containsKey('rating') &&
      data.containsKey('reviewCount') &&
      data.containsKey('isAvailable') &&
      data.containsKey('imageUrl');
}

class SyncAction {
  const SyncAction({
    required this.type,
    required this.menuName,
    required this.payload,
    this.docId,
    this.note = '',
  });

  final SyncActionType type;
  final String menuName;
  final Map<String, dynamic> payload;
  final String? docId;
  final String note;
}

class MenuSyncPlan {
  const MenuSyncPlan({
    required this.totalExistingDocs,
    required this.actions,
    required this.missingMenuNames,
    required this.invalidDocs,
    required this.unmanagedMenuNames,
  });

  final int totalExistingDocs;
  final List<SyncAction> actions;
  final List<String> missingMenuNames;
  final List<String> invalidDocs;
  final List<String> unmanagedMenuNames;

  int get createCount =>
      actions.where((a) => a.type == SyncActionType.create).length;
  int get updateCount =>
      actions.where((a) => a.type == SyncActionType.update).length;
  int get completeCount =>
      actions.where((a) => a.type == SyncActionType.skipAlreadyComplete).length;
}

class SyncExecutionResult {
  const SyncExecutionResult({
    required this.created,
    required this.updated,
    required this.skipped,
  });

  final int created;
  final int updated;
  final int skipped;
}

/// Membuat payload skema v2 aman untuk dokumen yang sudah ada atau baru.
/// Mempertahankan nilai valid dari dokumen lama (`existing`) dan hanya
/// mengisi default dari [seed] jika field belum ada atau tidak valid.
Map<String, dynamic> buildSafeV2MenuPayload({
  required Map<String, dynamic> seed,
  Map<String, dynamic>? existing,
}) {
  final src = existing ?? const <String, dynamic>{};

  String pickString(
    List<String> keys,
    String fallback, {
    required int maxLen,
    bool allowEmpty = true,
  }) {
    for (final key in keys) {
      final value = src[key];
      if (value is String) {
        final trimmed = value.trim();
        if (trimmed.length <= maxLen && (allowEmpty || trimmed.isNotEmpty)) {
          return trimmed;
        }
      }
    }
    return fallback;
  }

  String pickCategory(String fallback) {
    final value = src['category'] ?? src['kategori'];
    if (value is String && MenuModel.isValidCategory(value.trim())) {
      return value.trim();
    }
    return fallback;
  }

  num pickPrice(num fallback) {
    final parsed = MenuModel.parseFlexibleNumber(src['price'] ?? src['harga']);
    if (parsed != null && parsed > 0 && parsed <= 100000000) {
      return parsed == parsed.roundToDouble() ? parsed.round() : parsed;
    }
    return fallback;
  }

  bool pickBool(List<String> keys, bool fallback) {
    for (final key in keys) {
      final parsed = MenuModel.parseFlexibleBool(src[key]);
      if (parsed != null) return parsed;
    }
    return fallback;
  }

  double pickRating(double fallback) {
    final value = src['rating'];
    if (value is num &&
        !value.isNaN &&
        !value.isInfinite &&
        value >= 0 &&
        value <= 5) {
      return value.toDouble();
    }
    return fallback;
  }

  int pickReviewCount(int fallback) {
    final value = src['reviewCount'];
    if (value is num &&
        !value.isNaN &&
        !value.isInfinite &&
        value >= 0 &&
        value <= 10000000) {
      return value.round();
    }
    return fallback;
  }

  String pickImageUrl(String fallback) {
    final value = src['imageUrl'];
    if (value is String && value.length <= 1000) {
      final trimmed = value.trim();
      if (trimmed.isEmpty ||
          trimmed.startsWith('https://') ||
          trimmed.startsWith('http://')) {
        return trimmed;
      }
    }
    return fallback;
  }

  return {
    'name': pickString(
      ['name', 'namaMenu'],
      seed['name'] as String,
      maxLen: 100,
      allowEmpty: false,
    ),
    'description': pickString(
      ['description', 'deskripsi'],
      seed['description'] as String,
      maxLen: 500,
    ),
    'price': pickPrice(seed['price'] as num),
    'category': pickCategory(seed['category'] as String),
    // Tandai Populer & Rekomendasi sesuai konfigurasi seed jika belum pernah
    // ditandai `true` di dokumen yang ada.
    'isPopular': pickBool(['isPopular'], false) || (seed['isPopular'] as bool),
    'isRecommended':
        pickBool(['isRecommended'], false) || (seed['isRecommended'] as bool),
    'rating': pickRating((seed['rating'] as num).toDouble()),
    'reviewCount': pickReviewCount(seed['reviewCount'] as int),
    'isAvailable': pickBool(
      ['isAvailable', 'isTersedia'],
      seed['isAvailable'] as bool,
    ),
    'imageUrl': pickImageUrl(seed['imageUrl'] as String),
  };
}

/// Menyusun rencana audit + tambah/update aman (tanpa menghapus dokumen).
/// Fungsi murni ini dapat diuji unit test tanpa koneksi Firebase.
MenuSyncPlan planMenuSync(
  List<ExistingMenuDoc> existingDocs, {
  List<Map<String, dynamic>> targetMenus = baselineEightMenus,
}) {
  final byKey = <String, ExistingMenuDoc>{};
  final invalidDocs = <String>[];
  final managedKeys = <String>{
    for (final m in targetMenus) normalizeMenuKey(m['name'] as String),
  };
  final unmanagedMenuNames = <String>[];

  for (final doc in existingDocs) {
    // Catat seluruh ketidaksesuaian tipe/field (termasuk yang berhasil
    // dipulihkan secara toleran oleh MenuModel.fromMap) agar terlihat di audit.
    final issues = MenuModel.auditDataIssues(doc.data);
    try {
      MenuModel.fromMap(id: doc.id, data: doc.data);
      if (issues.isNotEmpty) {
        invalidDocs.add(
          '${doc.id} (${doc.rawName ?? 'tanpa nama'}): ${issues.join('; ')}',
        );
      }
    } on FormatException catch (e) {
      final detail = issues.isNotEmpty ? issues.join('; ') : e.message;
      invalidDocs.add(
        '${doc.id} (${doc.rawName ?? 'tanpa nama'}) [DILEWATI]: $detail',
      );
    }

    final rawName = doc.rawName;
    if (rawName == null) continue;

    final key = normalizeMenuKey(rawName);
    byKey.putIfAbsent(key, () => doc);

    if (!managedKeys.contains(key)) {
      unmanagedMenuNames.add(rawName);
    }
  }

  final actions = <SyncAction>[];
  final missingMenuNames = <String>[];

  for (final seed in targetMenus) {
    final name = seed['name'] as String;
    final key = normalizeMenuKey(name);
    final existing = byKey[key];

    if (existing == null) {
      missingMenuNames.add(name);
      actions.add(
        SyncAction(
          type: SyncActionType.create,
          menuName: name,
          payload: buildSafeV2MenuPayload(seed: seed),
          note: 'Belum ada — akan ditambahkan.',
        ),
      );
      continue;
    }

    final nextPayload = buildSafeV2MenuPayload(
      seed: seed,
      existing: existing.data,
    );

    final needsMigration = existing.hasLegacyKeys || !existing.hasAllV2Keys;
    final popularChanged =
        existing.data['isPopular'] != nextPayload['isPopular'];
    final recommendedChanged =
        existing.data['isRecommended'] != nextPayload['isRecommended'];
    final ratingMissing = existing.data['rating'] == null;
    final reviewMissing = existing.data['reviewCount'] == null;
    final imageMissing = existing.data['imageUrl'] == null;

    if (!needsMigration &&
        !popularChanged &&
        !recommendedChanged &&
        !ratingMissing &&
        !reviewMissing &&
        !imageMissing) {
      actions.add(
        SyncAction(
          type: SyncActionType.skipAlreadyComplete,
          menuName: name,
          docId: existing.id,
          payload: nextPayload,
          note: 'Sudah lengkap (skema v2 & status Populer/Rekomendasi sesuai).',
        ),
      );
      continue;
    }

    final reasons = <String>[];
    if (needsMigration) reasons.add('migrasi ke skema v2');
    if (popularChanged) reasons.add('isPopular=${nextPayload['isPopular']}');
    if (recommendedChanged) {
      reasons.add('isRecommended=${nextPayload['isRecommended']}');
    }
    if (ratingMissing || reviewMissing || imageMissing) {
      reasons.add('lengkapi rating/reviewCount/imageUrl');
    }

    actions.add(
      SyncAction(
        type: SyncActionType.update,
        menuName: name,
        docId: existing.id,
        payload: nextPayload,
        note: 'Update aman: ${reasons.join(', ')}.',
      ),
    );
  }

  return MenuSyncPlan(
    totalExistingDocs: existingDocs.length,
    actions: actions,
    missingMenuNames: missingMenuNames,
    invalidDocs: invalidDocs,
    unmanagedMenuNames: unmanagedMenuNames,
  );
}

Future<MenuSyncPlan> auditFirestoreMenus({
  FirebaseFirestore? firestore,
  FirebaseAuth? auth,
}) async {
  final firebaseAuth = auth ?? FirebaseAuth.instance;
  if (firebaseAuth.currentUser == null) {
    throw StateError('Harus login sebagai admin sebelum audit koleksi menus.');
  }

  final db = firestore ?? FirebaseFirestore.instance;
  final snapshot = await db.collection('menus').get();
  final docs = snapshot.docs
      .map((doc) => ExistingMenuDoc(id: doc.id, data: doc.data()))
      .toList();

  return planMenuSync(docs);
}

/// Menjalankan tambah & update aman sesuai [plan] (TANPA pernah memanggil delete).
///
/// Menambahkan `updatedAt: FieldValue.serverTimestamp()` saat menulis agar lolos
/// validasi `firestore.rules` meskipun dokumen sebelumnya memiliki `updatedAt`.
Future<SyncExecutionResult> applyMenuSyncPlan(
  MenuSyncPlan plan, {
  FirebaseFirestore? firestore,
  FirebaseAuth? auth,
}) async {
  if (kReleaseMode) {
    throw StateError('Sinkronisasi menu dilarang dijalankan pada build rilis.');
  }

  final firebaseAuth = auth ?? FirebaseAuth.instance;
  if (firebaseAuth.currentUser == null) {
    throw StateError('Harus login sebagai admin sebelum menulis ke Firestore.');
  }

  final db = firestore ?? FirebaseFirestore.instance;
  final menusRef = db.collection('menus');

  var created = 0;
  var updated = 0;
  var skipped = 0;

  for (final action in plan.actions) {
    switch (action.type) {
      case SyncActionType.create:
        await menusRef.add({
          ...action.payload,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        created++;
      case SyncActionType.update:
        // Replace aman tanpa delete() agar tidak mencampur key lama & v2
        // (sesuai validasi hasExactKeys di firestore.rules).
        await menusRef.doc(action.docId!).set({
          ...action.payload,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        updated++;
      case SyncActionType.skipAlreadyComplete:
        skipped++;
    }
  }

  return SyncExecutionResult(
    created: created,
    updated: updated,
    skipped: skipped,
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kReleaseMode) {
    debugPrint('Sync menu dibatalkan: tidak boleh jalan di build rilis.');
    return;
  }

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const _SyncMenusApp());
}

class _SyncMenusApp extends StatefulWidget {
  const _SyncMenusApp();

  @override
  State<_SyncMenusApp> createState() => _SyncMenusAppState();
}

class _SyncMenusAppState extends State<_SyncMenusApp> {
  static const String _seedEmail = String.fromEnvironment('SEED_EMAIL');
  static const String _seedPassword = String.fromEnvironment('SEED_PASSWORD');
  static const bool _autoApply = bool.fromEnvironment('AUTO_APPLY');

  bool _isBusy = true;
  bool _signedInHere = false;
  String? _error;
  MenuSyncPlan? _plan;
  SyncExecutionResult? _result;

  @override
  void initState() {
    super.initState();
    _loadAudit();
  }

  @override
  void dispose() {
    if (_signedInHere) {
      FirebaseAuth.instance.signOut();
    }
    super.dispose();
  }

  Future<void> _ensureSignedIn() async {
    final auth = FirebaseAuth.instance;
    if (auth.currentUser != null) return;
    if (_seedEmail.isEmpty || _seedPassword.isEmpty) {
      throw StateError(
        'Kredensial admin belum diberikan.\n'
        'Jalankan dengan --dart-define=SEED_EMAIL=... '
        '--dart-define=SEED_PASSWORD=...',
      );
    }
    await auth.signInWithEmailAndPassword(
      email: _seedEmail,
      password: _seedPassword,
    );
    _signedInHere = true;
  }

  Future<void> _loadAudit() async {
    setState(() {
      _isBusy = true;
      _error = null;
    });

    try {
      await _ensureSignedIn();
      final plan = await auditFirestoreMenus();
      SyncExecutionResult? result;
      if (_autoApply && (plan.createCount > 0 || plan.updateCount > 0)) {
        result = await applyMenuSyncPlan(plan);
      }
      if (!mounted) return;
      setState(() {
        _plan = plan;
        _result = result;
        _isBusy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _isBusy = false;
      });
    }
  }

  Future<void> _applyPlan() async {
    final plan = _plan;
    if (plan == null) return;
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      final result = await applyMenuSyncPlan(plan);
      final refreshed = await auditFirestoreMenus();
      if (!mounted) return;
      setState(() {
        _result = result;
        _plan = refreshed;
        _isBusy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _isBusy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Audit & Sync 8 Menu Awal'),
          backgroundColor: const Color(0xFFC92A2A),
          foregroundColor: Colors.white,
        ),
        body: _isBusy
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.red),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadAudit,
                            child: const Text('Muat Ulang Audit'),
                          ),
                        ],
                      ),
                    ),
                  )
                : plan == null
                    ? const SizedBox.shrink()
                    : ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          if (_result != null)
                            Card(
                              color: const Color(0xFFE6F6EC),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Text(
                                  'Selesai! Ditambahkan: ${_result!.created}, '
                                  'Diperbarui: ${_result!.updated}, '
                                  'Dilewati (lengkap): ${_result!.skipped}.',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(height: 8),
                          Text(
                            'Ringkasan Koleksi `menus`: '
                            '${plan.totalExistingDocs} dokumen ada '
                            '(Tambah: ${plan.createCount}, '
                            'Update: ${plan.updateCount}, '
                            'Lengkap: ${plan.completeCount})',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          if (plan.invalidDocs.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            const Text(
                              'Dokumen gagal parse (rawan tidak tampil):',
                              style: TextStyle(
                                color: Color(0xFFC92A2A),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            for (final msg in plan.invalidDocs) Text('• $msg'),
                          ],
                          if (plan.unmanagedMenuNames.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(
                              'Dokumen lain (tidak diubah/dihapus): '
                              '${plan.unmanagedMenuNames.join(', ')}',
                            ),
                          ],
                          const SizedBox(height: 16),
                          for (final action in plan.actions)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                action.type == SyncActionType.create
                                    ? Icons.add_circle_outline
                                    : action.type == SyncActionType.update
                                        ? Icons.edit_outlined
                                        : Icons.check_circle_outline,
                                color: action.type == SyncActionType.create
                                    ? const Color(0xFFC92A2A)
                                    : action.type == SyncActionType.update
                                        ? const Color(0xFFB87800)
                                        : const Color(0xFF1A7F44),
                              ),
                              title: Text(action.menuName),
                              subtitle: Text(
                                '${action.note}\n'
                                'Populer: ${action.payload['isPopular']} • '
                                'Rekomendasi: ${action.payload['isRecommended']}',
                              ),
                              isThreeLine: true,
                            ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed:
                                (plan.createCount > 0 || plan.updateCount > 0)
                                    ? _applyPlan
                                    : null,
                            child: const Text('Terapkan Tambah & Update Aman'),
                          ),
                        ],
                      ),
      ),
    );
  }
}
