import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/notification_badge_icon.dart';
import '../providers/usine_providers.dart';
import '../widgets/material_card.dart';

class UsineMatieresScreen extends ConsumerWidget {
  const UsineMatieresScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final materialsAsync = ref.watch(availableMaterialsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Matières Disponibles',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.inventory_2_outlined, color: AppColors.primary),
            onPressed: () => context.push('/usine/reservations'),
            tooltip: 'Mes réservations',
          ),
          IconButton(
            icon: const Icon(Icons.forum_outlined, color: AppColors.primary),
            onPressed: () => context.push('/conversations'),
            tooltip: 'Messagerie ZTT',
          ),
          const NotificationBadgeIcon(
            targetRoute: '/usine/notifications',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(availableMaterialsProvider),
        child: materialsAsync.when(
          data: (materials) {
            if (materials.isEmpty) {
              return const Center(
                child: Text('Aucune matière disponible pour le moment.'),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(24),
              itemCount: materials.length,
              itemBuilder: (context, index) {
                final material = materials[index];
                return MaterialCard(
                  type: material.material,
                  quantity: '${material.quantity} ${material.unit}',
                  provenance: material.zttInfo?['name'] ?? 'ZTT Inconnue',
                  date: '', // Model doesn't have date, could use a default or omit
                  onTap: () {
                    context.push('/usine/matiere_detail', extra: material);
                  },
                  onReserve: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      await ref.read(usineRepositoryProvider).buyMaterial(
                        materialId: material.id,
                        factoryId: '',
                        amount: material.pricePerUnit * material.quantity,
                      );
                      ref.invalidate(availableMaterialsProvider);
                      ref.invalidate(reservedMaterialsProvider);
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text('${material.material} réservé avec succès ! Transmis au ZTT. Retrouvez-le dans Mes réservations.'),
                          backgroundColor: AppColors.primary,
                        ),
                      );
                    } catch (e) {
                      messenger.showSnackBar(
                        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')), backgroundColor: AppColors.error),
                      );
                    }
                  },
                  onRetrieve: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      await ref.read(usineRepositoryProvider).markMaterialRecovered(material.id);
                      ref.invalidate(availableMaterialsProvider);
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text('Récupération de ${material.material} confirmée !'),
                          backgroundColor: const Color(0xFF2E7D32),
                        ),
                      );
                    } catch (e) {
                      messenger.showSnackBar(
                        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')), backgroundColor: AppColors.error),
                      );
                    }
                  },
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(child: Text('Erreur: $err')),
        ),
      ),
    );
  }
}
