import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/usine_providers.dart';

/// Mes réservations (V2 blocage 8).
/// Un lot réservé disparaît de « Matières Disponibles » : cette vue permet
/// à l'usine de retrouver ses lots réservés et de les récupérer
/// (GET /api/factory/materials/reserved, PUT .../recover).
class UsineReservationsScreen extends ConsumerWidget {
  const UsineReservationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reservedAsync = ref.watch(reservedMaterialsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Mes réservations',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(reservedMaterialsProvider),
            tooltip: 'Rafraîchir',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(reservedMaterialsProvider),
        child: reservedAsync.when(
          data: (materials) {
            if (materials.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 120),
                  Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Center(
                    child: Text(
                      'Aucune matière réservée.',
                      style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
                    ),
                  ),
                  SizedBox(height: 8),
                  Center(
                    child: Text(
                      'Réservez un lot depuis « Matières Disponibles » : il apparaîtra ici pour être récupéré.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(24),
              itemCount: materials.length,
              itemBuilder: (context, index) {
                final material = materials[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                material.material,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${material.quantity} ${material.unit}',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined, size: 16, color: AppColors.textSecondary),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                material.zttInfo?['name'] ?? 'ZTT Inconnue',
                                style: const TextStyle(color: AppColors.textSecondary),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'Réservé par votre usine',
                            style: TextStyle(color: Colors.orange, fontWeight: FontWeight.w600, fontSize: 12),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final messenger = ScaffoldMessenger.of(context);
                              try {
                                await ref.read(usineRepositoryProvider).markMaterialRecovered(material.id);
                                ref.invalidate(reservedMaterialsProvider);
                                ref.invalidate(availableMaterialsProvider);
                                ref.invalidate(usineStatsProvider);
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text('Récupération de ${material.material} confirmée !'),
                                    backgroundColor: const Color(0xFF2E7D32),
                                  ),
                                );
                              } catch (e) {
                                final message = e.toString().replaceFirst('Exception: ', '');
                                messenger.showSnackBar(
                                  SnackBar(content: Text(message), backgroundColor: AppColors.error),
                                );
                              }
                            },
                            icon: const Icon(Icons.check_circle_outline, size: 20, color: Colors.white),
                            label: const Text(
                              'Récupérer',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              elevation: 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Impossible de charger vos réservations. Vérifiez votre connexion puis réessayez.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
