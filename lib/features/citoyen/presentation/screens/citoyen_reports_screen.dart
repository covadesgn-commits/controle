import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/citoyen_providers.dart';

/// Écran « Mes signalements » : liste des signalements du citoyen connecté,
/// avec le statut de chacun. Un tap ouvre le détail avec le tracker
/// d'avancement (Reçu → Pris en charge → En route → Collecté).
class CitoyenReportsScreen extends ConsumerWidget {
  const CitoyenReportsScreen({super.key});

  static String statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'reçu':
      case 'recu':
        return 'Reçu';
      case 'acceptée':
      case 'accepté':
        return 'Pris en charge';
      case 'en_route':
      case 'en route':
        return 'En route';
      case 'collectée':
      case 'collecté':
        return 'Collecté';
      case 'livrée_ztt':
        return 'Livré au centre de tri';
      case 'tri_effectué':
        return 'Tri effectué';
      case 'disponible_matière':
        return 'Matière disponible';
      case 'récupéré_usine':
      case 'recupere_usine':
        return 'Récupéré par l\u2019usine';
      case 'rejetée':
      case 'rejeté':
        return 'Rejeté';
      case 'annulée':
      case 'annulé':
        return 'Annulé';
      default:
        return status;
    }
  }

  static Color statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'collectée':
      case 'collecté':
      case 'livrée_ztt':
      case 'tri_effectué':
      case 'disponible_matière':
      case 'récupéré_usine':
      case 'recupere_usine':
        return const Color(0xFF2E7D32);
      case 'rejetée':
      case 'rejeté':
      case 'annulée':
      case 'annulé':
        return const Color(0xFFD32F2F);
      case 'en_route':
      case 'en route':
        return const Color(0xFF9C27B0);
      case 'acceptée':
      case 'accepté':
        return const Color(0xFFE65100);
      default:
        return AppColors.primary;
    }
  }

  String _formatDate(String? raw) {
    if (raw == null) return '';
    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt == null) return '';
    final months = [
      'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin',
      'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportsAsync = ref.watch(myReportsProvider);

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text(
          'Mes signalements',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        backgroundColor: AppColors.getBackgroundColor(context),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.textPrimary),
            tooltip: 'Actualiser',
            onPressed: () => ref.invalidate(myReportsProvider),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(myReportsProvider),
        child: reportsAsync.when(
          data: (reports) {
            if (reports.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 60),
                  Center(
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.08),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.delete_sweep_outlined,
                            size: 48,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Aucun signalement pour le moment',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Signalez un dépôt de déchets depuis l\u2019accueil pour le suivre ici.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.getTextSecondaryColor(context),
                          ),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () => context.push('/report_waste'),
                          icon: const Icon(Icons.add),
                          label: const Text('Signaler des déchets'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              itemCount: reports.length,
              itemBuilder: (context, index) {
                final r = reports[index];
                final status = (r['status'] ?? 'reçu').toString();
                final category = (r['category'] ?? 'Déchet').toString();
                final description = (r['description'] ?? '').toString();
                final pme = r['assignedPME'];
                final pmeName = pme is Map
                    ? (pme['pmeInfo'] is Map
                            ? (pme['pmeInfo']['businessName'] as String?)
                            : null) ??
                        (pme['name'] as String?)
                    : null;
                final dateLabel = _formatDate(
                  (r['createdAt'] ?? r['created_at'])?.toString(),
                );

                return Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: AppColors.getSurfaceColor(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.getBorderColor(context)),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => context.push(
                        '/citoyen/signalements/detail',
                        extra: r,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.delete_sweep_outlined,
                                    color: AppColors.primary,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Déchets ${category.toUpperCase()}',
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      if (dateLabel.isNotEmpty)
                                        Text(
                                          dateLabel,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.getTextSecondaryColor(context),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusColor(status).withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    statusLabel(status),
                                    style: TextStyle(
                                      color: statusColor(status),
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (description.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(
                                description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                            if (pmeName != null && pmeName.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.business_outlined,
                                    size: 15,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Pris en charge par $pmeName',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppColors.getTextSecondaryColor(context),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
          error: (err, _) => ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 60),
              Center(
                child: Text(
                  'Erreur de récupération des signalements : $err',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
