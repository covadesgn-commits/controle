import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/notification_badge_icon.dart';
import '../providers/usine_providers.dart';
import '../widgets/order_card.dart';

class UsineCommandesScreen extends ConsumerWidget {
  const UsineCommandesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(factoryOrdersProvider);
    final currencyFormat = NumberFormat('#,###', 'fr_FR');

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text(
          'Commandes Reçues',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.getSurfaceColor(context),
        foregroundColor: AppColors.getTextPrimaryColor(context),
        elevation: 0,
        centerTitle: false,
        actions: const [
          NotificationBadgeIcon(
            targetRoute: '/usine/notifications',
          ),
          SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(factoryOrdersProvider),
        child: ordersAsync.when(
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
                          color: AppColors.primary.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.receipt_long_outlined, size: 54, color: AppColors.primary),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Aucune commande reçue',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Les commandes passées par les citoyens sur la Marketplace apparaîtront ici avec tous leurs détails.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              );
            }

            return _buildOrdersList(orders, currencyFormat, ref);
          },
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
          // Correctif V2 blocage 9 : en cas d'erreur de rafraîchissement,
          // on garde la liste précédemment chargée au lieu d'afficher un
          // faux « Aucune commande reçue ».
          error: (err, stack) {
            final previous = ordersAsync.valueOrNull;
            if (previous != null && previous.isNotEmpty) {
              return Column(
                children: [
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Actualisation impossible : liste affichée non à jour. Tirez vers le bas pour réessayer.',
                      style: TextStyle(fontSize: 12, color: Colors.brown),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  Expanded(child: _buildOrdersList(previous, currencyFormat, ref)),
                ],
              );
            }
            return Center(child: Text('Erreur: $err'));
          },
        ),
      ),
    );
  }

  Widget _buildOrdersList(
    List<Map<String, dynamic>> orders,
    NumberFormat currencyFormat,
    WidgetRef ref,
  ) {
            return ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];
                final orderId = (order['_id'] ?? order['id'] ?? '').toString();
                final shortId = orderId.length > 6 ? orderId.substring(orderId.length - 6) : orderId;

                final buyer = order['buyer'] as Map<String, dynamic>?;
                final client = buyer?['name'] ?? order['users']?['name'] ?? 'Client CoVaDeS';
                final phone = buyer?['phone'] ?? order['shippingAddress']?['phone'] ?? '';
                final commune = order['shippingAddress']?['commune'] ?? buyer?['location']?['commune'] ?? 'Labé Centre';

                final items = (order['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];
                final itemNames = items.map((it) => '${it['quantity'] ?? 1}x ${it['name'] ?? 'Article'}').join(', ');
                final productName = itemNames.isNotEmpty ? itemNames : (order['factory_products']?['name'] ?? 'Produit Marketplace');
                final totalQty = items.fold<int>(0, (sum, it) => sum + ((it['quantity'] as num?)?.toInt() ?? 1));

                final totalAmount = order['totalAmount'] != null
                    ? '${currencyFormat.format(order['totalAmount'])} GNF'
                    : '';
                final status = (order['orderStatus'] ?? order['status'] ?? 'Confirmée').toString();

                final rawDate = order['createdAt'] ?? order['createdat'];
                final dateStr = rawDate != null
                    ? (DateTime.tryParse(rawDate.toString())?.toString().split(' ')[0] ?? '')
                    : '';

                return OrderCard(
                  orderId: shortId,
                  product: productName,
                  quantity: '$totalQty article${totalQty > 1 ? 's' : ''}',
                  amount: totalAmount,
                  status: status,
                  date: dateStr,
                  clientName: client,
                  clientPhone: phone,
                  address: commune,
                  onTap: () {
                    context.push('/usine/commande_detail', extra: order);
                  },
                  onValidate: () async {
                    try {
                      await ref.read(usineRepositoryProvider).updateOrderStatus(orderId, 'processing');
                      // Correctif V2 blocage 9 : on attend le
                      // rafraîchissement ; en cas d'échec la liste
                      // précédente reste affichée (voir _refreshOrders).
                      await _refreshOrders(ref);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Commande #$shortId marquée en cours de préparation !'),
                            backgroundColor: AppColors.primary,
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error),
                        );
                      }
                    }
                  },
                  onDeliver: () async {
                    try {
                      await ref.read(usineRepositoryProvider).updateOrderStatus(orderId, 'delivered');
                      await _refreshOrders(ref);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Commande #$shortId marquée comme livrée !'),
                            backgroundColor: AppColors.primary,
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error),
                        );
                      }
                    }
                  },
                );
              },
            );
  }

  /// Rafraîchit la liste des commandes après un changement de statut.
  /// En cas d'échec, le provider conserve la liste précédente et
  /// l'utilisateur est informé par la bannière de la branche error.
  Future<void> _refreshOrders(WidgetRef ref) async {
    try {
      ref.invalidate(factoryOrdersProvider);
      await ref.read(factoryOrdersProvider.future);
    } catch (_) {
      // La liste précédente reste affichée ; rien à faire ici.
    }
  }
}
