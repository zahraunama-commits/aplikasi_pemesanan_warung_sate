import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/models/order_model.dart';

/// Badge status pesanan dengan warna semantik konsisten untuk alur pelanggan.
class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  final String status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final style = _OrderStatusStyle.fromStatus(status);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 2.5 : 4,
      ),
      decoration: BoxDecoration(
        color: style.backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: style.borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            style.icon,
            size: compact ? 11.5 : 13,
            color: style.textColor,
          ),
          const SizedBox(width: 4),
          Text(
            style.label,
            style: TextStyle(
              color: style.textColor,
              fontSize: compact ? 10.5 : 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderStatusStyle {
  const _OrderStatusStyle({
    required this.label,
    required this.icon,
    required this.textColor,
    required this.backgroundColor,
    required this.borderColor,
  });

  final String label;
  final IconData icon;
  final Color textColor;
  final Color backgroundColor;
  final Color borderColor;

  factory _OrderStatusStyle.fromStatus(String status) {
    final normalized = status.trim().toLowerCase();

    if (normalized == OrderModel.statusMenunggu || normalized == 'pending') {
      return const _OrderStatusStyle(
        label: 'Menunggu',
        icon: Icons.schedule_rounded,
        textColor: Color(0xFF8A5A00),
        backgroundColor: Color(0xFFFFF4D1),
        borderColor: Color(0xFFF3D782),
      );
    }

    if (normalized == OrderModel.statusDiproses || normalized == 'processing') {
      return const _OrderStatusStyle(
        label: 'Diproses',
        icon: Icons.local_fire_department_rounded,
        textColor: Color(0xFF0E5A8A),
        backgroundColor: Color(0xFFE6F3FA),
        borderColor: Color(0xFFB5DCF0),
      );
    }

    if (normalized == OrderModel.statusSelesai || normalized == 'completed') {
      return const _OrderStatusStyle(
        label: 'Selesai',
        icon: Icons.check_circle_rounded,
        textColor: Color(0xFF1A7F44),
        backgroundColor: Color(0xFFE6F6EC),
        borderColor: Color(0xFFB2E2C4),
      );
    }

    if (normalized == OrderModel.statusDibatalkan ||
        normalized == 'cancelled' ||
        normalized == 'canceled') {
      return const _OrderStatusStyle(
        label: 'Dibatalkan',
        icon: Icons.cancel_rounded,
        textColor: Color(0xFFA61E1E),
        backgroundColor: Color(0xFFFDECEC),
        borderColor: Color(0xFFF2BEBE),
      );
    }

    final fallbackLabel = status.trim().isEmpty
        ? 'Menunggu'
        : '${status.trim()[0].toUpperCase()}${status.trim().substring(1)}';
    return _OrderStatusStyle(
      label: fallbackLabel,
      icon: Icons.info_outline_rounded,
      textColor: const Color(0xFF5C524A),
      backgroundColor: const Color(0xFFF3EFEA),
      borderColor: const Color(0xFFE8DFD6),
    );
  }
}
