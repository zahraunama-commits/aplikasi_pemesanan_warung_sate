import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter_kelompok_keren/models/cart_item_model.dart';
import 'package:flutter_kelompok_keren/models/menu_model.dart';

/// State keranjang belanja in-memory untuk alur pelanggan.
///
/// Mendukung tambah item dari katalog `menus`, ubah jumlah (+/-),
/// hapus item, kosongkan keranjang, serta perhitungan total porsi & harga.
class CartService extends ChangeNotifier {
  final Map<String, CartItemModel> _items = <String, CartItemModel>{};

  UnmodifiableListView<CartItemModel> get items =>
      UnmodifiableListView<CartItemModel>(_items.values);

  bool get isEmpty => _items.isEmpty;

  bool get isNotEmpty => _items.isNotEmpty;

  int get totalQty => _items.values.fold(0, (acc, item) => acc + item.qty);

  int get totalPorsi => totalQty;

  double get totalHarga =>
      _items.values.fold<double>(0, (acc, item) => acc + item.subtotal);

  int quantityFor(String menuId) => _items[menuId]?.qty ?? 0;

  /// Menambahkan satu porsi [menu] ke keranjang.
  ///
  /// Mengembalikan `false` dan menolak perubahan apabila `menu.isTersedia`
  /// bernilai `false` sebagai proteksi ganda selain menonaktifkan tombol UI.
  bool addItem(MenuModel menu) {
    if (!menu.isTersedia) {
      return false;
    }

    final existing = _items[menu.id];
    if (existing != null) {
      _items[menu.id] = existing.copyWith(
        menu: menu,
        qty: existing.qty + 1,
      );
    } else {
      _items[menu.id] = CartItemModel(menu: menu, qty: 1);
    }

    notifyListeners();
    return true;
  }

  /// Menambah jumlah item di keranjang sebanyak 1.
  /// Mengembalikan `false` jika item tidak ditemukan atau menu sedang habis.
  bool incrementQty(String menuId) {
    final existing = _items[menuId];
    if (existing == null || !existing.menu.isTersedia) {
      return false;
    }

    _items[menuId] = existing.copyWith(qty: existing.qty + 1);
    notifyListeners();
    return true;
  }

  /// Mengurangi jumlah item di keranjang sebanyak 1.
  /// Jika jumlah mencapai 0, item otomatis dihapus dari keranjang.
  /// Mengembalikan `true` jika item terhapus, `false` jika hanya berkurang
  /// atau item tidak ditemukan.
  bool decrementQty(String menuId) {
    final existing = _items[menuId];
    if (existing == null) {
      return false;
    }

    if (existing.qty <= 1) {
      _items.remove(menuId);
      notifyListeners();
      return true;
    }

    _items[menuId] = existing.copyWith(qty: existing.qty - 1);
    notifyListeners();
    return false;
  }

  /// Menghapus satu item dari keranjang berdasarkan [menuId].
  /// Mengembalikan `true` jika item berhasil dihapus.
  bool removeItem(String menuId) {
    final removed = _items.remove(menuId);
    if (removed == null) {
      return false;
    }

    notifyListeners();
    return true;
  }

  /// Membersihkan seluruh isi keranjang.
  void clear() {
    if (_items.isEmpty) return;
    _items.clear();
    notifyListeners();
  }
}
