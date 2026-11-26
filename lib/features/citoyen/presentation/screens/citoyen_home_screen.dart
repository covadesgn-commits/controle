import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/theme.dart';
import '../../../../shared/widgets/covades_animated_entry.dart';
import '../../../../shared/widgets/covades_state_view.dart';
import '../../../../shared/widgets/covades_status_badge.dart';
import '../../../../shared/widgets/notification_badge_icon.dart';
import '../providers/citoyen_providers.dart';

class CitoyenHomeScreen extends ConsumerWidget {
  const CitoyenHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recentActions = ref.watch(recentActionsProvider);
    final userProfileAsync = ref.watch(userProfileProvider);
    final activeSubAsync = ref.watch(activePMESubscriptionProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            ref.invalidate(recentReportsProvider);
            ref.invalidate(recentSubscriptionsProvider);
            ref.invalidate(recentActionsProvider);
            ref.invalidate(userProfileProvider);
            ref.invalidate(activePMESubscriptionProvider);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Header (Location + Welcome + Notification Bell)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.lg,
                    AppSpacing.xl,
                    AppSpacing.md,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: userProfileAsync.when(
                          data: (profile) {
                            final name = (profile?['name'] ?? 'Citoyen').toString();
                            final commune = (profile?['commune'] ?? profile?['location_commune'] ?? '').toString();
                            final city = (profile?['city'] ?? 'Conakry').toString();
                            final locationLabel = commune.isNotEmpty ? '$commune, $city' : city;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on_rounded,
                                      size: 15,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Flexible(
                                      child: Text(
                                        locationLabel,
                                        style: textTheme.labelMedium?.copyWith(
                                          color: AppColors.primary,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Bonjour, $name',
                                  style: textTheme.headlineMedium,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            );
                          },
                          loading: () => Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Localisation...', style: textTheme.bodySmall),
                              const SizedBox(height: 4),
                              Text('Chargement...', style: textTheme.titleLarge),
                            ],
                          ),
                          error: (_, __) => Text('Espace Citoyen', style: textTheme.headlineMedium),
                        ),
                      ),
                      const NotificationBadgeIcon(
                        targetRoute: '/notifications',
                        inCircleContainer: true,
                      ),
                    ],
                  ),
                ),
              ),

              // Hero CoVaDeS Primary Card
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                  child: CovadesAnimatedEntry(
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: AppRadius.xxlBorder,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.white.withValues(alpha: 0.16),
                                  borderRadius: AppRadius.pillBorder,
                                ),
                                child: activeSubAsync.when(
                                  data: (pmeName) => Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        pmeName != null
                                            ? Icons.verified_rounded
                                            : Icons.info_outline_rounded,
                                        size: 13,
                                        color: AppColors.white,
                                      ),
                                      const SizedBox(width: AppSpacing.xs),
                                      Text(
                                        pmeName != null ? 'Abonné : $pmeName' : 'Aucun abonnement actif',
                                        style: const TextStyle(
                                          color: AppColors.white,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                  loading: () => const Text(
                                    'Vérification abonnement...',
                                    style: TextStyle(color: AppColors.white, fontSize: 11.5),
                                  ),
                                  error: (_, __) => const Text(
                                    'CoVaDeS Citoyen',
                                    style: TextStyle(color: AppColors.white, fontSize: 11.5),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          const Text(
                            'Agissez pour une ville propre',
                            style: TextStyle(
                              color: AppColors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Souscrivez à une PME locale ou signalez un dépôt de déchets en quelques secondes.',
                            style: TextStyle(
                              color: AppColors.white.withValues(alpha: 0.9),
                              fontSize: 12.5,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Row(
                            children: [
                              Expanded(
                                child: _ActionCard(
                                  title: 'Abonnement',
                                  subtitle: '30 000 GNF/mois',
                                  icon: Icons.business_center_outlined,
                                  onTap: () => context.push('/subscription'),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: _ActionCard(
                                  title: 'Signalement',
                                  subtitle: 'Photo + GPS',
                                  icon: Icons.add_a_photo_outlined,
                                  onTap: () => context.push('/report_waste'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Horizontal Circular Shortcuts (inspired by reference captures)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xl),
                  child: SizedBox(
                    height: 92,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                      children: [
                        _QuickCircleItem(
                          label: 'Signaler',
                          icon: Icons.report_problem_outlined,
                          onTap: () => context.push('/report_waste'),
                        ),
                        _QuickCircleItem(
                          label: 'Abonnement',
                          icon: Icons.handshake_outlined,
                          onTap: () => context.push('/subscription'),
                        ),
                        _QuickCircleItem(
                          label: 'Prestation',
                          icon: Icons.event_available_outlined,
                          onTap: () => context.go('/prestation'),
                        ),
                        _QuickCircleItem(
                          label: 'Boutique',
                          icon: Icons.storefront_outlined,
                          onTap: () => context.go('/marketplace'),
                        ),
                        _QuickCircleItem(
                          label: 'Commandes',
                          icon: Icons.receipt_long_outlined,
                          onTap: () => context.push('/citoyen/commandes'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Recent Actions Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.lg,
                    AppSpacing.xl,
                    AppSpacing.md,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Actions récentes', style: textTheme.titleLarge),
                      TextButton(
                        onPressed: () {
                          ref.invalidate(recentReportsProvider);
                          ref.invalidate(recentSubscriptionsProvider);
                          ref.invalidate(recentActionsProvider);
                        },
                        child: const Text('Actualiser'),
                      ),
                    ],
                  ),
                ),
              ),

              // Recent Actions Body
              recentActions.when(
                data: (actions) {
                  if (actions.isEmpty) {
                    return SliverToBoxAdapter(
                      child: CovadesEmptyView(
                        icon: Icons.recycling_rounded,
                        title: 'Aucune action récente',
                        message:
                            'Vos signalements et abonnements apparaîtront ici dès votre première action.',
                        actionLabel: 'Signaler un déchet',
                        onAction: () => context.push('/report_waste'),
                      ),
                    );
                  }
                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      0,
                      AppSpacing.xl,
                      AppSpacing.xxl,
                    ),
                    sliver: SliverList.builder(
                      itemCount: actions.length,
                      itemBuilder: (context, index) {
                        final action = actions[index];
                        return CovadesAnimatedEntry(
                          index: index,
                          child: _ActivityCard(
                            type: (action['type'] ?? 'Action').toString(),
                            description: (action['description'] ?? '').toString(),
                            date: action['date']?.toString(),
                            status: (action['status'] ?? 'reçu').toString(),
                          ),
                        );
                      },
                    ),
                  );
                },
                loading: () => const SliverToBoxAdapter(
                  child: CovadesLoadingView(itemCount: 3, itemHeight: 82),
                ),
                error: (err, _) => SliverToBoxAdapter(
                  child: CovadesErrorView(
                    message: 'Impossible de charger vos actions récentes.',
                    onRetry: () {
                      ref.invalidate(recentReportsProvider);
                      ref.invalidate(recentSubscriptionsProvider);
                      ref.invalidate(recentActionsProvider);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _ActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return CovadesTapScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.lg,
        ),
        decoration: AppDecorations.surfaceCard(
          context,
          radius: AppRadius.lg,
          withShadow: false,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.getPrimaryTintColor(context),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.primary, size: 24),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              title,
              textAlign: TextAlign.center,
              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickCircleItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickCircleItem({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.lg),
      child: CovadesTapScale(
        onTap: onTap,
        child: SizedBox(
          width: 68,
          child: Column(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: AppColors.getSubtleSurfaceColor(context),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.getBorderColor(context)),
                ),
                child: Icon(icon, color: AppColors.primary, size: 22),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.getTextPrimaryColor(context),
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  final String type;
  final String description;
  final String? date;
  final String status;

  const _ActivityCard({
    required this.type,
    required this.description,
    required this.status,
    this.date,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    String displayDate = '';
    if (date != null) {
      final dt = DateTime.tryParse(date!)?.toLocal();
      if (dt != null) {
        const months = [
          'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin',
          'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre'
        ];
        final hour = dt.hour.toString().padLeft(2, '0');
        final minute = dt.minute.toString().padLeft(2, '0');
        displayDate = '${dt.day} ${months[dt.month - 1]} ${dt.year} à $hour:$minute';
      }
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: AppSpacing.cardPadding,
      decoration: AppDecorations.surfaceCard(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                type,
                style: textTheme.labelMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              CovadesStatusBadge(status: status, compact: true),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            description,
            style: textTheme.titleSmall,
          ),
          if (displayDate.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(displayDate, style: textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}
