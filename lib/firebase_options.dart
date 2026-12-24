// File konfigurasi sementara agar proyek dapat lolos `flutter analyze` dan
// dikompilasi sebelum konfigurasi Firebase asli dibuat.
//
// PENTING:
// - File ini BELUM berisi kredensial Firebase asli (project: tugaskelompokverzan).
// - Jalankan `flutterfire configure --project=tugaskelompokverzan` untuk
//   menimpa file ini secara otomatis dengan kredensial asli dari Firebase.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return web;
      case TargetPlatform.iOS:
        return web;
      case TargetPlatform.macOS:
        return web;
      case TargetPlatform.windows:
        return web;
      case TargetPlatform.linux:
        return web;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDvHMOBP30s2gNN0iBrOKqKVPDI9Nbr7e8',
    appId: '1:97325501868:web:3a362cc45454e01685be09',
    messagingSenderId: '97325501868',
    projectId: 'tugaskelompokverzan',
    authDomain: 'tugaskelompokverzan.firebaseapp.com',
    storageBucket: 'tugaskelompokverzan.firebasestorage.app',
    measurementId: 'G-4XVHZ756ZB',
  );
}
