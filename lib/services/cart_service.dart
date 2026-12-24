import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter_kelompok_keren/models/cart_item_model.dart';
import 'package:flutter_kelompok_keren/models/menu_model.dart';

/// State keranjang belanja in-memory minimal untuk Fitur 2.
///
/// Fitur ubah qty, hapus item, dan checkout ke koleksi `orders` akan
/// ditambahkan pada Fitur 3 sesuai rencana bertahap.
class CartService extends ChangeNotifier {
  final Map<String, CartItemModel> _items = <String, CartItemModel>{};

  UnmodifiableListView<CartItemModel> get items =>
      UnmodifiableListView<CartItemModel>(_items.values);

  int get totalQty => _items.values.fold(0, (sum, item) => sum + item.qty);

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

  /// Membersihkan isi keranjang saat sesi berakhir (jika diperlukan).
  void clear() {
    if (_items.isEmpty) return;
    _items.clear();
    notifyListeners();
  }
}
