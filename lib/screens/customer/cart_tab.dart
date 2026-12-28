import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/models/cart_item_model.dart';
import 'package:flutter_kelompok_keren/models/menu_model.dart';
import 'package:flutter_kelompok_keren/models/order_model.dart';
import 'package:flutter_kelompok_keren/models/user_model.dart';
import 'package:flutter_kelompok_keren/services/cart_service.dart';
import 'package:flutter_kelompok_keren/services/order_service.dart';
import 'package:flutter_kelompok_keren/widgets/menu_card.dart';

/// Tab Keranjang interaktif untuk POV Pelanggan.
///
/// Menampilkan foto menu yang sama dengan Daftar Menu & Beranda melalui
/// [MenuThumbnail], mendukung +/- jumlah, hapus item, kosongkan keranjang,
/// serta Checkout langsung ke koleksi `orders` di Firestore.
class CustomerCartTab extends StatelessWidget {
  const CustomerCartTab({
    super.key,
    required this.user,
    required this.cartService,
    required this.orderService,
    required this.onBrowseMenu,
    required this.onOrderCreated,
  });

  final UserModel user;
  final CartService cartService;
  final OrderService orderService;
  final VoidCallback onBrowseMenu;
  final VoidCallback onOrderCreated;

  Future<void> _confirmClearCart(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Kosongkan Keranjang?',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: const Text(
            'Semua menu yang sudah dipilih di keranjang akan dihapus.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Kosongkan'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      cartService.clear();
    }
  }

  void _handleDecrement(BuildContext context, CartItemModel item) {
    final removed = cartService.decrementQty(item.menu.id);
    if (removed) {
      _showRemovedSnackBar(context, item.menu.namaMenu);
    }
  }

  void _handleRemove(BuildContext context, CartItemModel item) {
    final removed = cartService.removeItem(item.menu.id);
    if (removed) {
      _showRemovedSnackBar(context, item.menu.namaMenu);
    }
  }

  void _showRemovedSnackBar(BuildContext context, String menuName) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text('$menuName dihapus dari keranjang.'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _openCheckoutSheet(BuildContext context) async {
    if (cartService.isEmpty) return;

    final createdOrder = await showModalBottomSheet<OrderModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CheckoutSheet(
        user: user,
        cartService: cartService,
        orderService: orderService,
      ),
    );

    if (createdOrder == null || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF1A7F44),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        content: Text(
          'Pesanan #${createdOrder.shortId} berhasil dibuat '
          '(${createdOrder.totalHargaFormatted}).',
        ),
      ),
    );
    onOrderCreated();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SafeArea(
      child: ListenableBuilder(
        listenable: cartService,
        builder: (context, _) {
          final items = cartService.items;
          final totalPorsi = cartService.totalPorsi;
          final totalHarga = cartService.totalHarga;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 12, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Keranjang',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: colors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            items.isEmpty
                                ? 'Belum ada item dipilih'
                                : '$totalPorsi porsi dipilih',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (items.isNotEmpty)
                      TextButton.icon(
                        onPressed: () => _confirmClearCart(context),
                        icon: const Icon(
                          Icons.delete_sweep_outlined,
                          size: 18,
                        ),
                        label: const Text('Kosongkan'),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: items.isEmpty
                    ? _EmptyCartView(onBrowseMenu: onBrowseMenu)
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        children: [
                          for (final item in items) ...[
                            _CartItemCard(
                              item: item,
                              onDecrement: () =>
                                  _handleDecrement(context, item),
                              onIncrement: () =>
                                  cartService.incrementQty(item.menu.id),
                              onRemove: () => _handleRemove(context, item),
                            ),
                            const SizedBox(height: 10),
                          ],
                          const SizedBox(height: 6),
                          _CartSummaryCard(
                            totalPorsi: totalPorsi,
                            totalHarga: totalHarga,
                          ),
                        ],
                      ),
              ),
              if (items.isNotEmpty)
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border(top: BorderSide(color: colors.outline)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Total ($totalPorsi porsi)',
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            MenuModel.formatRupiah(totalHarga),
                            style: TextStyle(
                              color: colors.primary,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: () => _openCheckoutSheet(context),
                          icon: const Icon(
                            Icons.shopping_bag_rounded,
                            size: 19,
                          ),
                          label: const Text('Checkout'),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _EmptyCartView extends StatelessWidget {
  const _EmptyCartView({required this.onBrowseMenu});

  final VoidCallback onBrowseMenu;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.shopping_bag_outlined,
                    size: 32,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Keranjang Kosong',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Pilih menu favoritmu dari tab Menu untuk mulai memesan '
                  'di Warung Sate Ayam Annie.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: onBrowseMenu,
                    child: const Text('Lihat Katalog Menu'),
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

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.item,
    required this.onDecrement,
    required this.onIncrement,
    required this.onRemove,
  });

  final CartItemModel item;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outline),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4B3728).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          MenuThumbnail(
            menu: item.menu,
            width: 64,
            height: 64,
            borderRadius: 14,
            iconSize: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.menu.namaMenu,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      onPressed: onRemove,
                      tooltip: 'Hapus item',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 30,
                        minHeight: 30,
                      ),
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: colors.onSurfaceVariant,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${item.menu.hargaFormatted} / porsi',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        MenuModel.formatRupiah(item.subtotal),
                        style: TextStyle(
                          color: colors.primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                    _QuantityStepper(
                      qty: item.qty,
                      canIncrement: item.menu.isTersedia,
                      onDecrement: onDecrement,
                      onIncrement: onIncrement,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.qty,
    required this.canIncrement,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int qty;
  final bool canIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF3EFEA),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.outline),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperButton(
            icon: Icons.remove_rounded,
            tooltip: qty <= 1 ? 'Hapus item' : 'Kurangi jumlah',
            backgroundColor: Colors.white,
            iconColor: colors.onSurface,
            onTap: onDecrement,
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 30),
            child: Text(
              '$qty',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.onSurface,
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
            ),
          ),
          _StepperButton(
            icon: Icons.add_rounded,
            tooltip: 'Tambah jumlah',
            backgroundColor:
                canIncrement ? colors.primary : const Color(0xFFDAD3CB),
            iconColor: Colors.white,
            onTap: canIncrement ? onIncrement : null,
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.tooltip,
    required this.backgroundColor,
    required this.iconColor,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color backgroundColor;
  final Color iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: backgroundColor,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 28,
            height: 28,
            child: Icon(icon, size: 17, color: iconColor),
          ),
        ),
      ),
    );
  }
}

class _CartSummaryCard extends StatelessWidget {
  const _CartSummaryCard({
    required this.totalPorsi,
    required this.totalHarga,
  });

  final int totalPorsi;
  final double totalHarga;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Ringkasan Pesanan',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                'Total Porsi',
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
              const Spacer(),
              Text(
                '$totalPorsi porsi',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(),
          const SizedBox(height: 10),
          Row(
            children: [
              const Text(
                'Total Harga',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              const Spacer(),
              Text(
                MenuModel.formatRupiah(totalHarga),
                style: TextStyle(
                  color: colors.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 16.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CheckoutSheet extends StatefulWidget {
  const _CheckoutSheet({
    required this.user,
    required this.cartService,
    required this.orderService,
  });

  final UserModel user;
  final CartService cartService;
  final OrderService orderService;

  @override
  State<_CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends State<_CheckoutSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  final _tableController = TextEditingController();
  final _noteController = TextEditingController();

  String _orderType = OrderModel.tipeTakeAway;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.nama);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _tableController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submitOrder() async {
    if (_isSubmitting) return;
    setState(() => _errorMessage = null);

    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    try {
      final created = await widget.orderService.createOrder(
        userId: widget.user.uid,
        cartItems: widget.cartService.items.toList(growable: false),
        namaPemesan: _nameController.text,
        tipePesanan: _orderType,
        nomorMeja:
            _orderType == OrderModel.tipeDineIn ? _tableController.text : '',
        catatan: _noteController.text,
      );

      widget.cartService.clear();

      if (!mounted) return;
      Navigator.of(context).pop(created);
    } on OrderFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isSubmitting = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal menyimpan pesanan. Silakan coba lagi.';
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final items = widget.cartService.items;
    final totalPorsi = widget.cartService.totalPorsi;
    final totalHarga = widget.cartService.totalHarga;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return PopScope(
      canPop: !_isSubmitting,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
          maxWidth: 430,
        ),
        padding: EdgeInsets.only(bottom: bottomInset),
        decoration: const BoxDecoration(
          color: Color(0xFFFAF6F2),
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 10),
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD6CEC5),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Konfirmasi Checkout',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '$totalPorsi porsi • ${MenuModel.formatRupiah(totalHarga)}',
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _isSubmitting
                          ? null
                          : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_errorMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colors.errorContainer,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: colors.error.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.error_outline_rounded,
                                  color: colors.error,
                                  size: 19,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _errorMessage!,
                                    style: TextStyle(
                                      color: colors.onErrorContainer,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: colors.outline),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Tipe Pesanan',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: ChoiceChip(
                                      label: const SizedBox(
                                        width: double.infinity,
                                        child: Text(
                                          'Take-away',
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                      selected: _orderType ==
                                          OrderModel.tipeTakeAway,
                                      onSelected: _isSubmitting
                                          ? null
                                          : (_) => setState(
                                                () => _orderType =
                                                    OrderModel.tipeTakeAway,
                                              ),
                                      showCheckmark: false,
                                      selectedColor: colors.primary,
                                      backgroundColor:
                                          const Color(0xFFF3EFEA),
                                      labelStyle: TextStyle(
                                        color: _orderType ==
                                                OrderModel.tipeTakeAway
                                            ? Colors.white
                                            : colors.onSurface,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: ChoiceChip(
                                      label: const SizedBox(
                                        width: double.infinity,
                                        child: Text(
                                          'Dine-in',
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                      selected:
                                          _orderType == OrderModel.tipeDineIn,
                                      onSelected: _isSubmitting
                                          ? null
                                          : (_) => setState(
                                                () => _orderType =
                                                    OrderModel.tipeDineIn,
                                              ),
                                      showCheckmark: false,
                                      selectedColor: colors.primary,
                                      backgroundColor:
                                          const Color(0xFFF3EFEA),
                                      labelStyle: TextStyle(
                                        color:
                                            _orderType == OrderModel.tipeDineIn
                                                ? Colors.white
                                                : colors.onSurface,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _nameController,
                                enabled: !_isSubmitting,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(
                                  filled: true,
                                  fillColor: Colors.white,
                                  labelText: 'Nama Pemesan',
                                  prefixIcon: Icon(
                                    Icons.person_outline_rounded,
                                  ),
                                ),
                                validator: (value) {
                                  if ((value?.trim() ?? '').isEmpty) {
                                    return 'Nama pemesan wajib diisi.';
                                  }
                                  return null;
                                },
                              ),
                              if (_orderType == OrderModel.tipeDineIn) ...[
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _tableController,
                                  enabled: !_isSubmitting,
                                  decoration: const InputDecoration(
                                    filled: true,
                                    fillColor: Colors.white,
                                    labelText: 'Nomor Meja',
                                    hintText: 'Contoh: Meja 4',
                                    prefixIcon: Icon(
                                      Icons.table_restaurant_outlined,
                                    ),
                                  ),
                                  validator: (value) {
                                    if (_orderType == OrderModel.tipeDineIn &&
                                        (value?.trim() ?? '').isEmpty) {
                                      return 'Nomor meja wajib diisi untuk Dine-in.';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _noteController,
                                enabled: !_isSubmitting,
                                maxLines: 2,
                                maxLength: 500,
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: Colors.white,
                                  labelText: 'Catatan (opsional)',
                                  hintText:
                                      'Contoh: Bumbu dipisah, pedas sedang',
                                  prefixIcon: const Icon(
                                    Icons.sticky_note_2_outlined,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(18),
                                    borderSide:
                                        BorderSide(color: colors.outline),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(18),
                                    borderSide:
                                        BorderSide(color: colors.outline),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(18),
                                    borderSide: BorderSide(
                                      color: colors.primary,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: colors.outline),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Ringkasan Item',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              for (var i = 0; i < items.length; i++) ...[
                                if (i > 0) const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Text(
                                      '${items[i].qty}×',
                                      style: TextStyle(
                                        color: colors.primary,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        items[i].menu.namaMenu,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      MenuModel.formatRupiah(items[i].subtotal),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 10),
                              const Divider(),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  const Text(
                                    'Total Harga',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    MenuModel.formatRupiah(totalHarga),
                                    style: TextStyle(
                                      color: colors.primary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border(top: BorderSide(color: colors.outline)),
                ),
                child: SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submitOrder,
                    child: _isSubmitting
                        ? const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: 10),
                              Text('Menyimpan Pesanan...'),
                            ],
                          )
                        : Text(
                            'Konfirmasi Pesanan • '
                            '${MenuModel.formatRupiah(totalHarga)}',
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
