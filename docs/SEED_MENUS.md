# Panduan Seed Koleksi Firestore `menus` — Warung Sate Ayam Annie

Proyek Firebase: `tugaskelompokverzan`  
Koleksi: `menus` (Auto ID untuk setiap dokumen)

> Semua label **Madura** sudah diganti menjadi **Warung Sate Ayam Annie**.

## Skema Field (`menus/{menuId}`)

| Field | Tipe | Keterangan |
|---|---|---|
| `name` | `string` | Nama menu (1..100 karakter) |
| `description` | `string` | Deskripsi singkat menu (0..500 karakter) |
| `price` | `number` | Harga dalam Rupiah (bilangan positif) |
| `category` | `string` | `'Utama'`, `'Pendamping'`, atau `'Minuman'` |
| `isPopular` | `boolean` | Ditampilkan di bagian **Menu Populer** pada halaman Beranda |
| `isRecommended` | `boolean` | Ditampilkan di bagian **Rekomendasi Untukmu** pada halaman Beranda |
| `rating` | `number` | Nilai rating `0` sampai `5` |
| `reviewCount` | `number` | Jumlah ulasan (bilangan bulat `>= 0`) |
| `isAvailable` | `boolean` | Status ketersediaan menu (`true` = Tersedia, `false` = Habis) |
| `imageUrl` | `string` | URL HTTPS foto menu (boleh `""` — UI otomatis memakai ikon kategori) |

*(Model `MenuModel` juga tetap kompatibel mundur saat membaca dokumen lama dengan field `namaMenu`, `deskripsi`, `harga`, `kategori`, `isTersedia`, `updatedAt`.)*

## Daftar 8 Menu Seed

| No | `name` | `category` | `price` | `isPopular` | `isRecommended` | `rating` | `reviewCount` | `isAvailable` |
|---|---|---|---:|---|---|---:|---:|---|
| 1 | Sate Ayam Annie | Utama | 28000 | `true` | `true` | 4.9 | 245 | `true` |
| 2 | Sate Kambing | Utama | 42000 | `true` | `true` | 4.8 | 186 | `true` |
| 3 | Gule Kambing | Utama | 35000 | `true` | `false` | 4.8 | 142 | `true` |
| 4 | Ayam Bakar Annie *(tambahan)* | Utama | 25000 | `false` | `true` | 4.7 | 118 | `true` |
| 5 | Nasi Putih | Pendamping | 6000 | `false` | `true` | 4.6 | 120 | `true` |
| 6 | Lontong | Pendamping | 7000 | `false` | `true` | 4.7 | 98 | `true` |
| 7 | Es Teh Manis | Minuman | 5000 | `true` | `false` | 4.7 | 310 | `true` |
| 8 | Es Jeruk Segar *(tambahan)* | Minuman | 8000 | `false` | `true` | 4.7 | 89 | `true` |

## Cara Menjalankan Seed

### Opsi 1 — Melalui Helper Dart (`tool/seed_menus.dart`)

1. Pastikan `firestore.rules` terbaru sudah di-deploy ke project `tugaskelompokverzan`.
2. Pastikan akun admin sudah ada di Firebase Auth dan memiliki dokumen `users/{uid}` dengan `role: "admin"`.
3. Jalankan perintah berikut (debug only, idempoten — tidak menduplikasi menu yang sudah ada):

```powershell
flutter run -t tool/seed_menus.dart `
  --dart-define=SEED_EMAIL=admin@contoh.com `
  --dart-define=SEED_PASSWORD=password_admin_anda
```

### Opsi 2 — Input Manual di Firebase Console

Buka **Firestore Database** pada proyek `tugaskelompokverzan` → koleksi `menus` → **Add document** (Auto-ID), lalu isi setiap dokumen sesuai JSON berikut:

```json
[
  {
    "name": "Sate Ayam Annie",
    "description": "10 tusuk sate ayam pilihan dibakar arang dengan bumbu kacang khas Warung Sate Ayam Annie, taburan bawang goreng, dan kecap manis.",
    "price": 28000,
    "category": "Utama",
    "isPopular": true,
    "isRecommended": true,
    "rating": 4.9,
    "reviewCount": 245,
    "isAvailable": true,
    "imageUrl": ""
  },
  {
    "name": "Sate Kambing",
    "description": "10 tusuk sate kambing empuk tidak prengus, disajikan dengan bumbu kecap pedas, irisan bawang merah, dan cabai rawit segar.",
    "price": 42000,
    "category": "Utama",
    "isPopular": true,
    "isRecommended": true,
    "rating": 4.8,
    "reviewCount": 186,
    "isAvailable": true,
    "imageUrl": ""
  },
  {
    "name": "Gule Kambing",
    "description": "Kuah santan rempah gurih khas Warung Sate Ayam Annie dengan potongan daging kambing empuk dan taburan bawang goreng.",
    "price": 35000,
    "category": "Utama",
    "isPopular": true,
    "isRecommended": false,
    "rating": 4.8,
    "reviewCount": 142,
    "isAvailable": true,
    "imageUrl": ""
  },
  {
    "name": "Ayam Bakar Annie",
    "description": "Ayam bakar bumbu manis gurih racikan Warung Sate Ayam Annie dengan sambal terasi dan lalapan segar.",
    "price": 25000,
    "category": "Utama",
    "isPopular": false,
    "isRecommended": true,
    "rating": 4.7,
    "reviewCount": 118,
    "isAvailable": true,
    "imageUrl": ""
  },
  {
    "name": "Nasi Putih",
    "description": "Nasi putih pulen hangat sebagai pendamping sate dan gule.",
    "price": 6000,
    "category": "Pendamping",
    "isPopular": false,
    "isRecommended": true,
    "rating": 4.6,
    "reviewCount": 120,
    "isAvailable": true,
    "imageUrl": ""
  },
  {
    "name": "Lontong",
    "description": "Potongan lontong lembut padat khas pendamping Sate Ayam Annie.",
    "price": 7000,
    "category": "Pendamping",
    "isPopular": false,
    "isRecommended": true,
    "rating": 4.7,
    "reviewCount": 98,
    "isAvailable": true,
    "imageUrl": ""
  },
  {
    "name": "Es Teh Manis",
    "description": "Teh seduh segar dengan es batu dan tingkat manis pas penghilang dahaga.",
    "price": 5000,
    "category": "Minuman",
    "isPopular": true,
    "isRecommended": false,
    "rating": 4.7,
    "reviewCount": 310,
    "isAvailable": true,
    "imageUrl": ""
  },
  {
    "name": "Es Jeruk Segar",
    "description": "Perasan jeruk asli dingin manis segar, cocok menemani hidangan bakaran.",
    "price": 8000,
    "category": "Minuman",
    "isPopular": false,
    "isRecommended": true,
    "rating": 4.7,
    "reviewCount": 89,
    "isAvailable": true,
    "imageUrl": ""
  }
]
```

> Catatan `imageUrl`: setelah foto diunggah ke Firebase Storage atau host HTTPS yang mendukung CORS (untuk Flutter Web), perbarui field `imageUrl` masing-masing dokumen agar foto tampil otomatis di kartu menu dan Beranda.
