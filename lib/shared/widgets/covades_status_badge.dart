import 'package:flutter/material.dart';
import '../../core/theme/theme.dart';

/// Unified status pill badge aligned with Backend V1.0 enums and CoVaDeS semantic palette.
class CovadesStatusBadge extends StatelessWidget {
  final String status;
  final String? customLabel;
  final bool compact;

  const CovadesStatusBadge({
    super.key,
    required this.status,
    this.customLabel,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = _resolveStyle(status.toLowerCase().trim());

    return AnimatedContainer(
      duration: AppMotion.fast,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.sm : AppSpacing.md,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: style.color.withValues(alpha: AppColors.isDark(context) ? 0.2 : 0.12),
        borderRadius: AppRadius.pillBorder,
        border: Border.all(
          color: style.color.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (style.icon != null) ...[
            Icon(style.icon, size: compact ? 11 : 13, color: style.color),
            const SizedBox(width: 4),
          ],
          Text(
            customLabel ?? style.label,
            style: TextStyle(
              color: style.color,
              fontSize: compact ? 10.5 : 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  static _StatusStyle _resolveStyle(String s) {
    switch (s) {
      // Reports pipeline
      case 'reçu':
      case 'pending':
        return const _StatusStyle('En attente', AppColors.warning, Icons.schedule_rounded);
      case 'acceptée':
      case 'accepted':
      case 'confirmed':
        return const _StatusStyle('Acceptée', AppColors.primary, Icons.check_circle_outline_rounded);
      case 'en_route':
      case 'processing':
      case 'shipped':
        return const _StatusStyle('En cours', AppColors.primaryDark, Icons.local_shipping_outlined);
      case 'collectée':
      case 'livrée_ztt':
      case 'tri_effectué':
      case 'disponible_matière':
        return const _StatusStyle('Valorisation', AppColors.primaryDark, Icons.recycling_rounded);
      case 'récupéré_usine':
      case 'completed':
      case 'delivered':
      case 'approved':
      case 'active':
        return const _StatusStyle('Validé', AppColors.success, Icons.verified_rounded);
      case 'rejetée':
      case 'rejected':
      case 'annulée':
      case 'cancelled':
      case 'expired':
        return const _StatusStyle('Annulé', AppColors.error, Icons.cancel_outlined);
      default:
        return _StatusStyle(
          s.isEmpty ? 'Inconnu' : s.replaceAll('_', ' '),
          AppColors.textSecondary,
          null,
        );
    }
  }
}

class _StatusStyle {
  final String label;
  final Color color;
  final IconData? icon;

  const _StatusStyle(this.label, this.color, this.icon);
}
