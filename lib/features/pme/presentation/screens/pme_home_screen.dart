import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/notification_badge_icon.dart';
import '../../domain/models/pme_models.dart';
import '../providers/pme_providers.dart';

class PmeHomeScreen extends ConsumerStatefulWidget {
  const PmeHomeScreen({super.key});

  @override
  ConsumerState<PmeHomeScreen> createState() => _PmeHomeScreenState();
}

class _PmeHomeScreenState extends ConsumerState<PmeHomeScreen> {
  int _selectedDayIndex = DateTime.now().weekday - 1; // 0: Lundi, 6: Dimanche
  final Set<String> _completedClientCollections = {};
  final NumberFormat _currencyFormat = NumberFormat('#,###', 'fr_FR');

  final List<String> _weekDays = [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
    'Dimanche',
  ];

  Future<void> _makePhoneCall(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'\s+'), '');
    final uri = Uri.parse('tel:$cleanPhone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _refreshAll() async {
    ref.invalidate(pmeProfileProvider);
    ref.invalidate(wasteReportsProvider);
    ref.invalidate(pmeStatsProvider);
    ref.invalidate(pmeClientsProvider);
    ref.invalidate(pmePaymentHistoryProvider);
    ref.invalidate(pmePrestationsProvider);

    try {
      await Future.wait([
        ref.read(pmeProfileProvider.future),
        ref.read(wasteReportsProvider.future),
        ref.read(pmeStatsProvider.future),
        ref.read(pmeClientsProvider.future),
      ]);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(pmeProfileProvider);
    final reportsAsync = ref.watch(wasteReportsProvider);
    final statsAsync = ref.watch(pmeStatsProvider);
    final clientsAsync = ref.watch(pmeClientsProvider);

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(profileAsync),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refreshAll,
                color: AppColors.primary,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 12),

                      // Status Alert if pending or rejected
                      profileAsync.when(
                        data: (profile) {
                          if (profile == null) return const SizedBox.shrink();
                          if (profile.isPending) return _buildPendingNotice(profile);
                          if (profile.isRejected) return _buildRejectedNotice(profile);
                          return const SizedBox.shrink();
                        },
                        loading: () => const SizedBox.shrink(),
                        error: (_, __) => const SizedBox.shrink(),
                      ),

                      // Today's Collection Alert Banner
                      _buildCollectionAlertBanner(clientsAsync),
                      const SizedBox(height: 20),

                      // Operational Overview KPI cards
                      _buildSectionTitle('Gestion opérationnelle'),
                      const SizedBox(height: 12),
                      _buildManagementStats(statsAsync, reportsAsync),
                      const SizedBox(height: 24),

                      // Collection calendar
                      _buildSectionTitle('Calendrier des tournées de collecte'),
                      const SizedBox(height: 4),
                      Text(
                        'Consultez vos passages et validez la collecte auprès de vos ménages abonnés.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.getTextSecondaryColor(context),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildCollectionCalendar(clientsAsync),
                      const SizedBox(height: 24),

                      // Quick Operations Cards
                      _buildSectionTitle('Accès rapides'),
                      const SizedBox(height: 12),
                      _buildQuickActions(reportsAsync, clientsAsync),
                      const SizedBox(height: 24),

                      // Signalements récents de la commune
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildSectionTitle('Signalements récents'),
                          TextButton(
                            onPressed: () => context.go('/dashboard-pme/interventions'),
                            child: const Text('Voir tout', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _buildRecentReports(reportsAsync),
                      const SizedBox(height: 36),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _buildHeader(AsyncValue<PmeProfile?> profileAsync) {
    final profile = profileAsync.value;
    final companyName = profile?.businessName ?? profile?.name ?? 'Entreprise PME';
    final commune = profile?.locationCommune ?? 'Conakry';
    final zoneName = profile?.zoneName;
    final isApproved = profile?.isApproved ?? true;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      decoration: BoxDecoration(
        color: AppColors.getSurfaceColor(context),
        border: Border(
          bottom: BorderSide(
            color: Colors.grey.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        companyName,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isApproved ? const Color(0xFFE8F5E9) : const Color(0xFFFFF8E1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isApproved ? const Color(0xFF81C784) : const Color(0xFFFFB74D),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        isApproved ? 'Agréée Mairie' : 'En attente',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isApproved ? const Color(0xFF2E7D32) : const Color(0xFFE65100),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        zoneName != null && zoneName.isNotEmpty ? '$zoneName • $commune' : commune,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.getTextSecondaryColor(context),
                          fontWeight: FontWeight.w500,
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
          Row(
            children: [
              const NotificationBadgeIcon(
                targetRoute: '/pme_notifications',
              ),
              const SizedBox(width: 4),
              PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_vert,
                  color: AppColors.getTextPrimaryColor(context),
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                onSelected: (value) {
                  if (value == 'finances') {
                    context.push('/dashboard-pme/finances');
                  } else if (value == 'clients') {
                    context.go('/dashboard-pme/clients');
                  } else if (value == 'entreprise') {
                    context.go('/dashboard-pme/entreprise');
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem<String>(
                    value: 'finances',
                    child: Row(
                      children: [
                        Icon(Icons.account_balance_wallet_outlined, color: AppColors.primary, size: 20),
                        SizedBox(width: 12),
                        Text('Finances & Solde', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      ],
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'clients',
                    child: Row(
                      children: [
                        Icon(Icons.people_outline_rounded, color: AppColors.primary, size: 20),
                        SizedBox(width: 12),
                        Text('Gestion abonnés', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      ],
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'entreprise',
                    child: Row(
                      children: [
                        Icon(Icons.business_outlined, color: AppColors.primary, size: 20),
                        SizedBox(width: 12),
                        Text('Profil entreprise', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPendingNotice(PmeProfile profile) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFE082)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.hourglass_top_rounded, color: Color(0xFFF57F17), size: 22),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Compte en attente de validation',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFFE65100)),
                ),
              ),
              IconButton(
                tooltip: 'Vérifier le statut',
                icon: const Icon(Icons.refresh, size: 20, color: Color(0xFFF57F17)),
                onPressed: _refreshAll,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Votre dossier d\'agrément est actuellement examiné par la Mairie de ${profile.locationCommune ?? 'votre localité'}. Vos fonctionnalités opérationnelles seront activées dès acceptation.',
            style: const TextStyle(fontSize: 13, color: Color(0xFF5D4037), height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildRejectedNotice(PmeProfile profile) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEBEE),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFCDD2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.cancel_outlined, color: AppColors.error, size: 22),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Demande d\'agrément refusée',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.error),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            profile.rejectionReason != null && profile.rejectionReason!.isNotEmpty
                ? 'Motif : ${profile.rejectionReason}'
                : 'Votre demande n\'a pas été retenue par les services municipaux. Contactez votre commune pour plus d\'informations.',
            style: const TextStyle(fontSize: 13, color: Color(0xFF4A148C), height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildCollectionAlertBanner(AsyncValue<List<PmeClient>> clientsAsync) {
    final clients = clientsAsync.value ?? [];
    final todayIndex = DateTime.now().weekday - 1;
    final todayClients = _getClientsForDay(clients, todayIndex);
    final count = todayClients.length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.notifications_active_outlined, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Alerte collecte • ${_weekDays[todayIndex]}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  count > 0
                      ? '$count client(s) prévu(s) pour la tournée du jour'
                      : 'Aucun passage prévu pour aujourd\'hui',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Gérer les abonnés',
            icon: const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
            onPressed: () => context.go('/dashboard-pme/clients'),
          ),
        ],
      ),
    );
  }

  Widget _buildManagementStats(AsyncValue<PmeStats> statsAsync, AsyncValue<List<WasteReport>> reportsAsync) {
    final stats = statsAsync.value;
    final reports = reportsAsync.value ?? [];
    final totalReports = reports.length;
    final pendingReports = reports.where((r) => r.status.toLowerCase() == 'reçu' || r.status.toLowerCase() == 'recu').length;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildStatTile(
                label: 'Abonnés actifs',
                value: stats != null ? '${stats.activeClients}' : '0',
                icon: Icons.people_outline_rounded,
                badge: stats != null && stats.newSubscribersThisMonth > 0 ? '+${stats.newSubscribersThisMonth} ce mois' : null,
                onTap: () => context.go('/dashboard-pme/clients'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatTile(
                label: 'Revenus du mois',
                value: stats != null ? '${_currencyFormat.format(stats.monthlyRevenue)} GNF' : '0 GNF',
                icon: Icons.account_balance_wallet_outlined,
                onTap: () => context.push('/dashboard-pme/finances'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatTile(
                label: 'Signalements en attente',
                value: '$pendingReports',
                icon: Icons.warning_amber_rounded,
                iconColor: pendingReports > 0 ? const Color(0xFFE65100) : AppColors.primary,
                onTap: () => context.go('/dashboard-pme/interventions'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatTile(
                label: 'Collectes traitées',
                value: stats != null ? '${stats.totalCollections}' : '$totalReports',
                icon: Icons.check_circle_outline_rounded,
                onTap: () => context.go('/dashboard-pme/interventions'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatTile({
    required String label,
    required String value,
    required IconData icon,
    Color? iconColor,
    String? badge,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.getSurfaceColor(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: (iconColor ?? AppColors.primary).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor ?? AppColors.primary, size: 20),
                ),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      badge,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.getTextSecondaryColor(context),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<PmeClient> _getClientsForDay(List<PmeClient> clients, int dayIndex) {
    if (clients.isEmpty || dayIndex == 6) return []; // Dimanche repos
    return clients.where((c) {
      final hash = c.id.hashCode.abs();
      final day1 = hash % 6;
      final day2 = (day1 + 3) % 6;
      return dayIndex == day1 || dayIndex == day2;
    }).toList();
  }

  Widget _buildCollectionCalendar(AsyncValue<List<PmeClient>> clientsAsync) {
    return clientsAsync.when(
      data: (clients) {
        final currentDayClients = _getClientsForDay(clients, _selectedDayIndex);

        return Container(
          decoration: BoxDecoration(
            color: AppColors.getSurfaceColor(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Day selector
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: List.generate(_weekDays.length, (index) {
                    final isSelected = index == _selectedDayIndex;
                    final isToday = index == (DateTime.now().weekday - 1);
                    final dayClientsCount = _getClientsForDay(clients, index).length;

                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        onTap: () => setState(() => _selectedDayIndex = index),
                        borderRadius: BorderRadius.circular(14),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.primary : (isToday ? AppColors.primary.withValues(alpha: 0.08) : Colors.transparent),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected ? AppColors.primary : (isToday ? AppColors.primary : Colors.grey.withValues(alpha: 0.2)),
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                _weekDays[index].substring(0, 3),
                                style: TextStyle(
                                  color: isSelected ? Colors.white : AppColors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$dayClientsCount',
                                style: TextStyle(
                                  color: isSelected ? Colors.white.withValues(alpha: 0.9) : AppColors.getTextSecondaryColor(context),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Passage : ${_weekDays[_selectedDayIndex]}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    Text(
                      '${currentDayClients.length} ménage(s)',
                      style: TextStyle(fontSize: 12, color: AppColors.getTextSecondaryColor(context)),
                    ),
                  ],
                ),
              ),

              if (currentDayClients.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.event_available_outlined, size: 36, color: Colors.grey.shade400),
                        const SizedBox(height: 8),
                        Text(
                          _selectedDayIndex == 6
                              ? 'Jour de repos hebdomadaire (Dimanche)'
                              : 'Aucun ramassage prévu ce jour-ci',
                          style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  itemCount: currentDayClients.length,
                  separatorBuilder: (_, __) => Divider(height: 1, indent: 56, color: Colors.grey.withValues(alpha: 0.15)),
                  itemBuilder: (context, index) {
                    final client = currentDayClients[index];
                    final isDone = _completedClientCollections.contains(client.id);

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      leading: CircleAvatar(
                        radius: 18,
                        backgroundColor: isDone ? const Color(0xFFE8F5E9) : AppColors.primary.withValues(alpha: 0.1),
                        child: Icon(
                          isDone ? Icons.check : Icons.home_outlined,
                          color: isDone ? const Color(0xFF2E7D32) : AppColors.primary,
                          size: 18,
                        ),
                      ),
                      title: Text(
                        client.name,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          decoration: isDone ? TextDecoration.lineThrough : null,
                          color: isDone ? Colors.grey : AppColors.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        client.address ?? 'Adresse de collecte enregistrée',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (client.phone != null && client.phone!.isNotEmpty)
                            IconButton(
                              icon: const Icon(Icons.phone_outlined, size: 20, color: AppColors.primary),
                              onPressed: () => _makePhoneCall(client.phone!),
                            ),
                          InkWell(
                            onTap: () {
                              setState(() {
                                if (isDone) {
                                  _completedClientCollections.remove(client.id);
                                } else {
                                  _completedClientCollections.add(client.id);
                                }
                              });
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: isDone ? const Color(0xFFE8F5E9) : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isDone ? const Color(0xFF81C784) : Colors.grey.shade300,
                                ),
                              ),
                              child: Text(
                                isDone ? 'Collecté' : 'À faire',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isDone ? const Color(0xFF2E7D32) : Colors.grey.shade700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      },
      loading: () => const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator(color: AppColors.primary))),
      error: (_, __) => _emptyBox('Impossible de charger les tournées de collecte.'),
    );
  }

  Widget _buildQuickActions(AsyncValue<List<WasteReport>> reportsAsync, AsyncValue<List<PmeClient>> clientsAsync) {
    final reports = reportsAsync.value ?? [];
    final pendingCount = reports.where((r) => r.status.toLowerCase() == 'reçu' || r.status.toLowerCase() == 'recu').length;
    final clientsCount = clientsAsync.value?.length ?? 0;

    return Row(
      children: [
        Expanded(
          child: _buildActionTile(
            title: 'Interventions',
            subtitle: '$pendingCount en attente',
            icon: Icons.assignment_outlined,
            badgeCount: pendingCount > 0 ? pendingCount : null,
            onTap: () => context.go('/dashboard-pme/interventions'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildActionTile(
            title: 'Carte GPS',
            subtitle: 'Points de collecte',
            icon: Icons.map_outlined,
            onTap: () => context.go('/dashboard-pme/carte'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildActionTile(
            title: 'Abonnés',
            subtitle: '$clientsCount ménages',
            icon: Icons.people_outline_rounded,
            onTap: () => context.go('/dashboard-pme/clients'),
          ),
        ),
      ],
    );
  }

  Widget _buildActionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    int? badgeCount,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.getSurfaceColor(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 20),
                ),
                if (badgeCount != null && badgeCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(fontSize: 11, color: AppColors.getTextSecondaryColor(context)),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentReports(AsyncValue<List<WasteReport>> reportsAsync) {
    return reportsAsync.when(
      data: (reports) {
        if (reports.isEmpty) {
          return _emptyBox('Aucun signalement citoyen enregistré dans votre commune');
        }

        final recentList = reports.take(4).toList();

        return Container(
          decoration: BoxDecoration(
            color: AppColors.getSurfaceColor(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
          ),
          child: Column(
            children: [
              ...recentList.asMap().entries.map((entry) {
                final index = entry.key;
                final r = entry.value;
                final isLast = index == recentList.length - 1;
                final dateStr = DateFormat('dd/MM HH:mm', 'fr_FR').format(r.createdAt);

                return Column(
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.delete_outline, color: AppColors.primary, size: 20),
                      ),
                      title: Text(
                        '${r.category.isNotEmpty ? r.category[0].toUpperCase() + r.category.substring(1) : "Déchet"} • ${r.commune ?? ""}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      subtitle: Text(
                        r.address ?? 'Signalement • $dateStr',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: AppColors.getTextSecondaryColor(context)),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildStatusPill(r.status),
                          const SizedBox(width: 4),
                          const Icon(Icons.chevron_right, size: 18, color: Colors.grey),
                        ],
                      ),
                      onTap: () {
                        context.push('/dashboard-pme/interventions/details', extra: r);
                      },
                    ),
                    if (!isLast) Divider(height: 1, indent: 64, color: Colors.grey.withValues(alpha: 0.15)),
                  ],
                );
              }),
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextButton(
                  onPressed: () => context.go('/dashboard-pme/interventions'),
                  child: const Text('Voir toutes les interventions', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator(color: AppColors.primary))),
      error: (_, __) => _emptyBox('Erreur de chargement des signalements.'),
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
        label = 'REÇU';
        break;
      case 'acceptée':
      case 'accepté':
        bg = const Color(0xFFFFF8E1);
        fg = const Color(0xFFF57F17);
        label = 'ACCEPTÉ';
        break;
      case 'en route':
      case 'en_route':
        bg = const Color(0xFFF3E5F5);
        fg = const Color(0xFF7B1FA2);
        label = 'EN ROUTE';
        break;
      case 'collectée':
      case 'collecté':
        bg = const Color(0xFFE8F5E9);
        fg = const Color(0xFF2E7D32);
        label = 'COLLECTÉ';
        break;
      case 'livrée_ztt':
        bg = const Color(0xFFE0F2F1);
        fg = const Color(0xFF00796B);
        label = 'LIVRÉ ZTT';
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

  Widget _emptyBox(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.getSurfaceColor(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
      ),
      child: Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.getTextSecondaryColor(context), fontSize: 13),
        ),
      ),
    );
  }
}
