import 'package:flutter_kelompok_keren/models/menu_model.dart';

/// Item keranjang belanja pelanggan (in-memory) sebagai fondasi integrasi
/// tombol `+ Tambah ke keranjang` menuju Fitur 3 (Keranjang & Checkout).
class CartItemModel {
  const CartItemModel({
    required this.menu,
    required this.qty,
  }) : assert(qty > 0, 'Jumlah item minimal 1.');

  final MenuModel menu;
  final int qty;

  double get subtotal => menu.harga * qty;

  CartItemModel copyWith({
    MenuModel? menu,
    int? qty,
  }) {
    return CartItemModel(
      menu: menu ?? this.menu,
      qty: qty ?? this.qty,
    );
  }
}
