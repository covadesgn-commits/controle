import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/guinea_geography.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/notification_badge_icon.dart';
import '../providers/usine_providers.dart';

class UsineHomeScreen extends ConsumerWidget {
  const UsineHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currencyFormat = NumberFormat('#,###', 'fr_FR');
    final statsAsync = ref.watch(usineStatsProvider);
    final profileAsync = ref.watch(usineProfileProvider);
    final ordersAsync = ref.watch(factoryOrdersProvider);
    final materialsAsync = ref.watch(availableMaterialsProvider);

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text(
          'Tableau de Bord Usine',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
        ),
        backgroundColor: AppColors.getSurfaceColor(context),
        foregroundColor: AppColors.getTextPrimaryColor(context),
        elevation: 0,
        actions: const [
          NotificationBadgeIcon(
            targetRoute: '/usine/notifications',
          ),
          SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(usineStatsProvider);
          ref.invalidate(usineProfileProvider);
          ref.invalidate(factoryOrdersProvider);
          ref.invalidate(availableMaterialsProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome Header
              profileAsync.when(
                data: (profile) {
                  final name = profile['name'] ?? profile['businessName'] ?? 'Unité de Valorisation';
                  final location = profile['location'] as Map<String, dynamic>?;
                  final commune = location?['commune'] ??
                      profile['location_commune'] ??
                      GuineaGeography.defaultCommune;
                  // La ville n'est pas stockée dans le profil : elle se déduit de la commune.
                  final city = location?['city'] ??
                      profile['location_city'] ??
                      GuineaGeography.cityForCommuneOrDefault(commune);

                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.getSurfaceColor(context),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.getBorderColor(context)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.factory_rounded, color: AppColors.primary, size: 30),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Bienvenue,',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.location_on_outlined, size: 14, color: AppColors.primary),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      '$commune, $city',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
                error: (_, __) => const SizedBox(),
              ),

              const SizedBox(height: 20),

              // KPI Statistics Grid
              const Text(
                'Indicateurs d\'Activité',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),

              statsAsync.when(
                data: (stats) {
                  // Correctif V2 blocage 9 : l'API /api/factory/stats ne
                  // renvoie ni 'totalOrders' ni 'total_purchases' (elle
                  // renvoie 'totalSold' = unités vendues, pas un nombre de
                  // commandes) : le compteur restait à 0 alors que
                  // /api/factory/orders retourne 10 commandes. La source
                  // du compteur est donc la liste des commandes.
                  final totalOrders = ordersAsync.valueOrNull?.length ??
                      (stats['totalOrders'] ?? stats['total_purchases'] ?? 0) as num;
                  final totalRevenue = (stats['totalRevenue'] ?? stats['total_revenue'] ?? 0) as num;
                  final availableMaterials = (stats['availableMaterialsCount'] ?? stats['available_materials_count'] ?? 0) as num;
                  final totalProducts = (stats['totalProducts'] ?? stats['total_products'] ?? 0) as num;

                  return GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.25,
                    children: [
                      _buildStatCard(
                        context,
                        title: 'Commandes Reçues',
                        value: '$totalOrders',
                        subtitle: 'Ventes Marketplace',
                        icon: Icons.receipt_long_outlined,
                      ),
                      _buildStatCard(
                        context,
                        title: 'Chiffre d\'Affaires',
                        value: '${currencyFormat.format(totalRevenue)} GNF',
                        subtitle: 'Revenu total généré',
                        icon: Icons.account_balance_wallet_outlined,
                      ),
                      _buildStatCard(
                        context,
                        title: 'Matières ZTT',
                        value: '$availableMaterials lots',
                        subtitle: 'Disponibles au tri',
                        icon: Icons.recycling_outlined,
                      ),
                      _buildStatCard(
                        context,
                        title: 'Catalogue Produits',
                        value: '$totalProducts',
                        subtitle: 'Articles recyclés',
                        icon: Icons.inventory_2_outlined,
                      ),
                    ],
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
                error: (err, _) => Center(child: Text('Erreur statistiques: $err')),
              ),

              const SizedBox(height: 24),

              // Quick Actions
              const Text(
                'Accès Rapide',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildActionCard(
                      context,
                      title: 'Matières ZTT',
                      icon: Icons.recycling_rounded,
                      onTap: () => context.go('/usine/matieres'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildActionCard(
                      context,
                      title: 'Commandes',
                      icon: Icons.shopping_bag_outlined,
                      onTap: () => context.go('/usine/commandes'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildActionCard(
                      context,
                      title: 'Production',
                      icon: Icons.precision_manufacturing_outlined,
                      onTap: () => context.go('/usine/production'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Recent Orders Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Commandes Récentes',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/usine/commandes'),
                    child: const Text('Voir tout', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 4),

              ordersAsync.when(
                data: (orders) {
                  if (orders.isEmpty) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                      decoration: BoxDecoration(
                        color: AppColors.getSurfaceColor(context),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.getBorderColor(context)),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.inbox_outlined, size: 36, color: AppColors.textSecondary),
                          SizedBox(height: 8),
                          Text(
                            'Aucune commande reçue pour le moment',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                          ),
                        ],
                      ),
                    );
                  }

                  final recentOrders = orders.take(3).toList();
                  return Column(
                    children: recentOrders.map((order) {
                      final orderId = (order['_id'] ?? order['id'] ?? '').toString();
                      final shortId = orderId.length > 6 ? orderId.substring(orderId.length - 6) : orderId;
                      final buyer = order['buyer'] as Map<String, dynamic>?;
                      final clientName = buyer?['name'] ?? order['users']?['name'] ?? 'Client CoVaDeS';
                      final totalAmount = (order['totalAmount'] as num?)?.toInt() ?? 0;
                      final status = (order['orderStatus'] ?? order['status'] ?? 'Confirmée').toString();
                      final String statusLabel;
                      switch (status.toLowerCase()) {
                        case 'delivered':
                          statusLabel = 'Livrée';
                        case 'shipped':
                          statusLabel = 'En livraison';
                        case 'processing':
                          statusLabel = 'En préparation';
                        case 'cancelled':
                          statusLabel = 'Annulée';
                        default:
                          statusLabel = status.toLowerCase().contains('livr')
                              ? 'Livrée'
                              : (status.toLowerCase().contains('cours')
                                  ? 'En préparation'
                                  : 'Confirmée');
                      }

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: AppColors.getSurfaceColor(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.getBorderColor(context)),
                        ),
                        child: ListTile(
                          onTap: () => context.push('/usine/commande_detail', extra: order),
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.receipt_long_rounded, color: AppColors.primary, size: 20),
                          ),
                          title: Text(
                            'Cmd #$shortId - $clientName',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          subtitle: Text(
                            '${currencyFormat.format(totalAmount)} GNF • Statut: $statusLabel',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                          trailing: const Icon(Icons.chevron_right, color: AppColors.primary),
                        ),
                      );
                    }).toList(),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
                error: (err, _) => Text('Erreur commandes: $err'),
              ),

              const SizedBox(height: 24),

              // Available Materials Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Matières ZTT Prêtes à Récupérer',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/usine/matieres'),
                    child: const Text('Explorer', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 4),

              materialsAsync.when(
                data: (materials) {
                  if (materials.isEmpty) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                      decoration: BoxDecoration(
                        color: AppColors.getSurfaceColor(context),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.getBorderColor(context)),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.recycling_outlined, size: 36, color: AppColors.textSecondary),
                          SizedBox(height: 8),
                          Text(
                            'Aucune matière première triée disponible actuellement',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                          ),
                        ],
                      ),
                    );
                  }

                  final recentMaterials = materials.take(3).toList();
                  return Column(
                    children: recentMaterials.map((mat) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: AppColors.getSurfaceColor(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.getBorderColor(context)),
                        ),
                        child: ListTile(
                          onTap: () => context.go('/usine/matieres'),
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.scale_rounded, color: AppColors.primary, size: 20),
                          ),
                          title: Text(
                            '${mat.quantity} kg de ${mat.material.toUpperCase()}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          subtitle: Text(
                            'Centre ZTT : ${mat.zttName.isNotEmpty ? mat.zttName : "ZTT Partenaire"}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Disponible',
                              style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 11),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
                error: (err, _) => Text('Erreur matières: $err'),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.getSurfaceColor(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.getBorderColor(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 9,
              color: AppColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.getSurfaceColor(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.getBorderColor(context)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.primary, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 11,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
