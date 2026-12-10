import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/citoyen_providers.dart';

class CitoyenOrdersScreen extends ConsumerWidget {
  const CitoyenOrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(myOrdersProvider);
    final currencyFormat = NumberFormat('#,###', 'fr_FR');
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm', 'fr_FR');

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      appBar: AppBar(
        backgroundColor: AppColors.getSurfaceColor(context),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.getTextPrimaryColor(context)),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Mes Commandes Marketplace',
          style: TextStyle(
            color: AppColors.getTextPrimaryColor(context),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.primary),
            onPressed: () => ref.invalidate(myOrdersProvider),
          ),
        ],
      ),
      body: ordersAsync.when(
        data: (orders) {
          if (orders.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.receipt_long_outlined, size: 64, color: AppColors.primary),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Aucune commande enregistrée',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.getTextPrimaryColor(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Vos achats de matériaux valorisés auprès des usines partenaires apparaîtront ici.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.getTextSecondaryColor(context),
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () => context.go('/marketplace'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Visiter la marketplace', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(myOrdersProvider),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];
                final String orderId = (order['_id'] ?? order['id'] ?? '').toString();
                final String shortId = orderId.length > 8 ? orderId.substring(orderId.length - 8) : orderId;

                final rawDate = order['createdAt'] ?? order['created_at'];
                DateTime? date;
                if (rawDate != null) date = DateTime.tryParse(rawDate.toString());

                final String status = (order['orderStatus'] ?? order['status'] ?? 'confirmed').toString();
                final double totalAmount = (order['totalAmount'] as num?)?.toDouble() ?? 0.0;
                final String paymentMethod = (order['paymentMethod'] ?? 'orange_money').toString();
                final items = (order['items'] as List?) ?? [];
                final shipping = (order['shippingAddress'] as Map<String, dynamic>?) ?? {};

                Color statusColor;
                String statusLabel;
                switch (status) {
                  case 'delivered':
                    statusColor = const Color(0xFF2E7D32);
                    statusLabel = 'Livrée';
                    break;
                  case 'shipped':
                    statusColor = const Color(0xFF0288D1);
                    statusLabel = 'En livraison';
                    break;
                  case 'processing':
                    statusColor = const Color(0xFFEF6C00);
                    statusLabel = 'En préparation usine';
                    break;
                  case 'cancelled':
                    statusColor = AppColors.error;
                    statusLabel = 'Annulée';
                    break;
                  default:
                    statusColor = AppColors.primary;
                    statusLabel = 'Confirmée';
                }

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.getSurfaceColor(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.getBorderColor(context)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Commande #$shortId',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: AppColors.getTextPrimaryColor(context),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                statusLabel,
                                style: TextStyle(
                                  color: statusColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),

                        if (date != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            dateFormat.format(date),
                            style: TextStyle(fontSize: 12, color: AppColors.getTextSecondaryColor(context)),
                          ),
                        ],

                        const SizedBox(height: 12),
                        const Divider(),
                        const SizedBox(height: 8),

                        // Items list preview
                        ...items.map((item) {
                          final String itemName = (item['name'] ?? 'Article').toString();
                          final int qty = (item['quantity'] as num?)?.toInt() ?? 1;
                          final double price = (item['price'] as num?)?.toDouble() ?? 0.0;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.getBackgroundColor(context),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text('${qty}x', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    itemName,
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(
                                  '${currencyFormat.format(price * qty)} GNF',
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          );
                        }),

                        const SizedBox(height: 8),
                        const Divider(),
                        const SizedBox(height: 8),

                        // Destination & Payment Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.location_on_outlined, size: 14, color: AppColors.primary),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          '${shipping['commune'] ?? 'Labé Centre'} - ${shipping['address'] ?? ''}',
                                          style: TextStyle(fontSize: 11, color: AppColors.getTextSecondaryColor(context)),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Icon(
                                        paymentMethod == 'orange_money' ? Icons.phone_android : Icons.payments_outlined,
                                        size: 14,
                                        color: paymentMethod == 'orange_money' ? const Color(0xFFFF6600) : AppColors.primary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        paymentMethod == 'orange_money' ? 'Orange Money' : 'À la livraison',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: paymentMethod == 'orange_money' ? const Color(0xFFFF6600) : AppColors.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            // Total Amount
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text('Total', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                Text(
                                  '${currencyFormat.format(totalAmount)} GNF',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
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
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: AppColors.error, size: 48),
                const SizedBox(height: 12),
                Text('Impossible de charger les commandes: $err', textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => ref.invalidate(myOrdersProvider),
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
