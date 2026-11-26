import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/theme.dart';
import '../../../../shared/widgets/covades_animated_entry.dart';
import '../../../../shared/widgets/covades_state_view.dart';
import '../../../../shared/widgets/covades_status_badge.dart';
import '../providers/citoyen_providers.dart';

class CitoyenOrdersScreen extends ConsumerWidget {
  const CitoyenOrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(myOrdersProvider);
    final currencyFormat = NumberFormat('#,###', 'fr_FR');
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Mes Commandes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            onPressed: () => ref.invalidate(myOrdersProvider),
          ),
        ],
      ),
      body: ordersAsync.when(
        data: (orders) {
          if (orders.isEmpty) {
            return CovadesEmptyView(
              icon: Icons.receipt_long_outlined,
              title: 'Aucune commande enregistrée',
              message:
                  'Vos achats de matériaux valorisés auprès des usines partenaires apparaîtront ici.',
              actionLabel: 'Visiter la marketplace',
              onAction: () => context.go('/marketplace'),
            );
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async => ref.invalidate(myOrdersProvider),
            child: ListView.builder(
              padding: AppSpacing.pagePadding,
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];
                final String orderId = (order['_id'] ?? order['id'] ?? '').toString();
                final String shortId =
                    orderId.length > 8 ? orderId.substring(orderId.length - 8) : orderId;

                final rawDate = order['createdAt'] ?? order['created_at'];
                final DateTime? date =
                    rawDate != null ? DateTime.tryParse(rawDate.toString()) : null;

                final String status =
                    (order['orderStatus'] ?? order['status'] ?? 'confirmed').toString();
                final double totalAmount = (order['totalAmount'] as num?)?.toDouble() ?? 0.0;
                final String paymentMethod =
                    (order['paymentMethod'] ?? 'orange_money').toString();
                final items = (order['items'] as List?) ?? [];
                final shipping = (order['shippingAddress'] as Map<String, dynamic>?) ?? {};

                String statusLabel;
                switch (status) {
                  case 'delivered':
                    statusLabel = 'Livrée';
                    break;
                  case 'shipped':
                    statusLabel = 'En livraison';
                    break;
                  case 'processing':
                    statusLabel = 'En préparation';
                    break;
                  case 'cancelled':
                    statusLabel = 'Annulée';
                    break;
                  default:
                    statusLabel = 'Confirmée';
                }

                return CovadesAnimatedEntry(
                  index: index,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.lg),
                    padding: AppSpacing.cardPadding,
                    decoration: AppDecorations.surfaceCard(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Commande #$shortId', style: textTheme.titleSmall),
                            CovadesStatusBadge(
                              status: status,
                              customLabel: statusLabel,
                              compact: true,
                            ),
                          ],
                        ),
                        if (date != null) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(dateFormat.format(date), style: textTheme.bodySmall),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        const Divider(),
                        const SizedBox(height: AppSpacing.sm),
                        ...items.map((item) {
                          final itemMap = item is Map ? item : const {};
                          final String itemName = (itemMap['name'] ?? 'Article').toString();
                          final int qty = (itemMap['quantity'] as num?)?.toInt() ?? 1;
                          final double price = (itemMap['price'] as num?)?.toDouble() ?? 0.0;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.getSubtleSurfaceColor(context),
                                    borderRadius: AppRadius.smBorder,
                                  ),
                                  child: Text(
                                    '${qty}x',
                                    style: textTheme.labelMedium,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    itemName,
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: AppColors.getTextPrimaryColor(context),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(
                                  '${currencyFormat.format(price * qty)} GNF',
                                  style: textTheme.labelLarge,
                                ),
                              ],
                            ),
                          );
                        }),
                        const SizedBox(height: AppSpacing.sm),
                        const Divider(),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.location_on_outlined,
                                        size: 14,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(width: AppSpacing.xs),
                                      Expanded(
                                        child: Text(
                                          '${shipping['commune'] ?? 'Conakry'} - ${shipping['address'] ?? ''}',
                                          style: textTheme.bodySmall,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      Icon(
                                        paymentMethod == 'orange_money'
                                            ? Icons.phone_android_rounded
                                            : Icons.payments_outlined,
                                        size: 14,
                                        color: paymentMethod == 'orange_money'
                                            ? AppColors.warning
                                            : AppColors.primary,
                                      ),
                                      const SizedBox(width: AppSpacing.xs),
                                      Text(
                                        paymentMethod == 'orange_money'
                                            ? 'Orange Money'
                                            : 'À la livraison',
                                        style: textTheme.labelSmall?.copyWith(
                                          color: paymentMethod == 'orange_money'
                                              ? AppColors.warning
                                              : AppColors.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('Total', style: textTheme.bodySmall),
                                Text(
                                  '${currencyFormat.format(totalAmount)} GNF',
                                  style: textTheme.titleMedium?.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
        loading: () => const CovadesLoadingView(itemCount: 4, itemHeight: 130),
        error: (err, _) => CovadesErrorView(
          message: 'Impossible de charger vos commandes : $err',
          onRetry: () => ref.invalidate(myOrdersProvider),
        ),
      ),
    );
  }
}
