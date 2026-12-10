import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/notification_badge_icon.dart';
import '../providers/mairie_providers.dart';
import '../widgets/stat_card.dart';

class MairieDashboardScreen extends ConsumerWidget {
  const MairieDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(mairieProfileProvider);
    final totalAsync = ref.watch(mairieTotalReportsCountProvider);
    final pendingAsync = ref.watch(mairiePendingReportsCountProvider);
    final resolvedAsync = ref.watch(mairieResolvedReportsCountProvider);
    final globalStatsAsync = ref.watch(mairieGlobalStatsProvider);
    final pmesAsync = ref.watch(mairiePmesProvider);
    final zttsAsync = ref.watch(mairieZttsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            ref.invalidate(mairieProfileProvider);
            ref.invalidate(mairieTotalReportsCountProvider);
            ref.invalidate(mairiePendingReportsCountProvider);
            ref.invalidate(mairieResolvedReportsCountProvider);
            ref.invalidate(mairieGlobalStatsProvider);
            ref.invalidate(mairiePmesProvider);
            ref.invalidate(mairieZttsProvider);
          },
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildHeader(context, profileAsync),
                    const SizedBox(height: 24),

                    // Actions Rapides (including Centres ZTT & Équipes PME)
                    _buildSectionHeader('Gestion & Contrôle Municipal', () {}),
                    const SizedBox(height: 12),
                    _buildQuickActions(context, pmesAsync, zttsAsync),
                    const SizedBox(height: 28),

                    // Vue globale de l'écosystème
                    _buildSectionHeader('Aperçu Global de la Commune', () {}),
                    const SizedBox(height: 4),
                    const Text(
                      'Suivi en temps réel des usines, tonnages de tri ZTT et taux de recyclage.',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    _buildGlobalOverview(context, globalStatsAsync),
                    const SizedBox(height: 28),

                    // Vue d'ensemble des signalements
                    _buildStatsOverview(totalAsync, pendingAsync, resolvedAsync),
                    const SizedBox(height: 28),

                    // Signalements récents
                    _buildSectionHeader(
                      'Signalements de la commune',
                      () => context.push('/mairie/reports'),
                      actionLabel: 'Voir tout',
                    ),
                    const SizedBox(height: 12),
                    _buildRecentReportsList(context, ref),
                    const SizedBox(height: 32),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, AsyncValue<Map<String, dynamic>?> profileAsync) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: profileAsync.when(
            data: (profile) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Bonjour,',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  profile?['name'] ?? 'Mairie de Labé Centre',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
            error: (_, __) => const Text('Mairie'),
          ),
        ),
        const NotificationBadgeIcon(
          targetRoute: '/mairie/notifications',
          inCircleContainer: true,
        ),
      ],
    );
  }

  /// Global ecosystem overview: Usines, ZTT Tonnage, Recycled Tonnage, Recycling rate
  Widget _buildGlobalOverview(BuildContext context, AsyncValue<Map<String, dynamic>> globalStatsAsync) {
    return globalStatsAsync.when(
      data: (stats) {
        final factoriesCount = stats['factoriesCount'] ?? 0;
        final totalZttWeightTons = (stats['totalZttWeightTons'] as num?)?.toDouble() ?? 0.0;
        final totalRecycledTons = (stats['totalRecycledTons'] as num?)?.toDouble() ?? 0.0;
        final recyclingRate = (stats['recyclingRate'] as num?)?.toDouble() ?? 0.0;
        final pendingPmes = (stats['pendingPmesCount'] as num?)?.toInt() ?? 0;
        final pendingZtts = (stats['pendingZttsCount'] as num?)?.toInt() ?? 0;
        final totalPending = (stats['pendingValidationsCount'] as num?)?.toInt() ?? (pendingPmes + pendingZtts);

        return Column(
          children: [
            if (totalPending > 0) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF9E6),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFFD56B)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.pending_actions_rounded, color: Color(0xFFD97706), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Attention : $totalPending dossier${totalPending > 1 ? 's' : ''} en attente de validation ($pendingPmes PME, $pendingZtts ZTT).',
                        style: const TextStyle(
                          color: Color(0xFF92400E),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            Row(
              children: [
                Expanded(
                  child: _buildEcosystemCard(
                    title: 'Usines Partenaires',
                    value: '$factoriesCount inscrite${factoriesCount > 1 ? 's' : ''}',
                    subtitle: 'Filières de valorisation',
                    icon: Icons.factory_outlined,
                    color: AppColors.primary,
                    bg: AppColors.primary.withValues(alpha: 0.12),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildEcosystemCard(
                    title: 'Taux Recyclage',
                    value: '$recyclingRate%',
                    subtitle: 'Rapport tri / recyclage',
                    icon: Icons.eco_outlined,
                    color: AppColors.primary,
                    bg: AppColors.primary.withValues(alpha: 0.12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildEcosystemCard(
                    title: 'Trié par les ZTT',
                    value: '${totalZttWeightTons.toStringAsFixed(1)} Tonnes',
                    subtitle: 'Matières enregistrées',
                    icon: Icons.scale_outlined,
                    color: AppColors.primary,
                    bg: AppColors.primary.withValues(alpha: 0.12),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildEcosystemCard(
                    title: 'Recyclé Usines',
                    value: '${totalRecycledTons.toStringAsFixed(1)} Tonnes',
                    subtitle: 'Transformé et valorisé',
                    icon: Icons.transform_outlined,
                    color: AppColors.primary,
                    bg: AppColors.primary.withValues(alpha: 0.12),
                  ),
                ),
              ],
            ),
          ],
        );
      },
      loading: () => Container(
        height: 120,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      ),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildEcosystemCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color bg,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          ),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsOverview(AsyncValue<int> total, AsyncValue<int> pending, AsyncValue<int> resolved) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "État des Signalements de Déchets",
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
              child: StatCard(
                title: 'Total Reçus',
                value: total.when(data: (d) => '$d', loading: () => '...', error: (_, __) => '-'),
                icon: Icons.list_alt,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                title: 'En attente',
                value: pending.when(data: (d) => '$d', loading: () => '...', error: (_, __) => '-'),
                icon: Icons.pending_actions,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                title: 'Résolus',
                value: resolved.when(data: (d) => '$d', loading: () => '...', error: (_, __) => '-'),
                icon: Icons.check_circle_outline,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, VoidCallback onSeeAll, {String actionLabel = ''}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        if (actionLabel.isNotEmpty)
          TextButton(
            onPressed: onSeeAll,
            child: Text(
              actionLabel,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildQuickActions(
    BuildContext context,
    AsyncValue<List<Map<String, dynamic>>> pmesAsync,
    AsyncValue<List<Map<String, dynamic>>> zttsAsync,
  ) {
    final pmes = pmesAsync.value ?? [];
    final pendingPmeCount = pmes.where((p) {
      final info = (p['pmeInfo'] ?? p['pme_info']) as Map?;
      final s = (info?['validationStatus'] ?? info?['validation_status'] ?? p['validationStatus'] ?? '').toString().toLowerCase();
      final active = p['isActive'] ?? p['is_active'] ?? true;
      return s == 'pending' || (s.isEmpty && !active);
    }).length;

    final ztts = zttsAsync.value ?? [];
    final pendingZttCount = ztts.where((z) {
      final info = (z['zttInfo'] ?? z['ztt_info']) as Map?;
      final s = (info?['validationStatus'] ?? info?['validation_status'] ?? z['validationStatus'] ?? '').toString().toLowerCase();
      final active = z['isActive'] ?? z['is_active'] ?? true;
      return s == 'pending' || (s.isEmpty && !active);
    }).length;

    return Row(
      children: [
        Expanded(
          child: _QuickActionCard(
            icon: Icons.assignment_outlined,
            title: 'Signalements',
            color: AppColors.primary,
            onTap: () => context.push('/mairie/reports'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickActionCard(
            icon: Icons.group_outlined,
            title: 'Équipes PME',
            badgeCount: pendingPmeCount,
            color: AppColors.primary,
            onTap: () => context.push('/mairie/pmes'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickActionCard(
            icon: Icons.recycling_outlined,
            title: 'Centres ZTT',
            badgeCount: pendingZttCount,
            color: AppColors.primary,
            onTap: () => context.push('/mairie/ztts'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickActionCard(
            icon: Icons.map_outlined,
            title: 'Carte GPS',
            color: AppColors.primary,
            onTap: () => context.go('/mairie/carte'),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentReportsList(BuildContext context, WidgetRef ref) {
    final reportsAsync = ref.watch(mairieRecentReportsProvider);

    return reportsAsync.when(
      data: (reports) {
        if (reports.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: const Center(
              child: Text(
                'Aucun signalement citoyen enregistré dans votre commune.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            ),
          );
        }

        final topReports = reports.take(3).toList();

        return Column(
          children: topReports.map((report) {
            final loc = report['location'] as Map<String, dynamic>? ?? {};
            final address = (loc['address'] ?? report['location_address'] ?? 'Localisation non précisée').toString();
            final citizen = report['citizen'] as Map<String, dynamic>? ?? {};
            final citizenName = (citizen['name'] ?? 'Citoyen').toString();

            final photos = (report['photos'] is List) ? List<String>.from(report['photos']) : <String>[];
            final hasPhoto = photos.isNotEmpty && photos.first.startsWith('http');

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: InkWell(
                onTap: () => context.push('/mairie/reports'),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                        image: hasPhoto
                            ? DecorationImage(
                                image: NetworkImage(photos.first),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: !hasPhoto
                          ? const Icon(Icons.delete_outline, color: AppColors.primary, size: 24)
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            report['category'] ?? 'Déchets',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            address,
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Signalé par $citizenName',
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                          ),
                        ],
                      ),
                    ),
                    _buildStatusPill(report['status'] ?? 'reçu'),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildStatusPill(String status) {
    Color bg;
    Color fg;
    String label = status.toUpperCase();

    switch (status.toLowerCase()) {
      case 'reçu':
      case 'recu':
        bg = const Color(0xFFE3F2FD);
        fg = const Color(0xFF1976D2);
        break;
      case 'en_cours':
      case 'en cours':
        bg = const Color(0xFFFFF8E1);
        fg = const Color(0xFFF57F17);
        break;
      case 'resolu':
      case 'résolu':
        bg = const Color(0xFFE8F5E9);
        fg = const Color(0xFF2E7D32);
        break;
      default:
        bg = Colors.grey.shade100;
        fg = Colors.grey.shade700;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final int? badgeCount;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.color,
    this.badgeCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 22),
                ),
                if (badgeCount != null && badgeCount! > 0)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$badgeCount',
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 12,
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
