import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/french_labels.dart';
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
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(wasteReportsProvider);
    final statsAsync = ref.watch(pmeStatsProvider);
    final clientsAsync = ref.watch(pmeClientsProvider);
    final collectorsAsync = ref.watch(pmeCollectorsProvider);

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(wasteReportsProvider);
                  ref.invalidate(pmeStatsProvider);
                  ref.invalidate(pmeClientsProvider);
                  ref.invalidate(pmePaymentHistoryProvider);
                  try {
                    await Future.wait([
                      ref.read(wasteReportsProvider.future),
                      ref.read(pmeStatsProvider.future),
                      ref.read(pmeClientsProvider.future),
                    ]);
                  } catch (_) {}
                },
                color: AppColors.primary,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 12),

                      // Today's Alert Banner
                      _buildCollectionAlertBanner(clientsAsync),
                      const SizedBox(height: 20),

                      // Management Overview Stats (Abonnés, Prestations, etc.)
                      _buildSectionTitle('Gestion opérationnelle'),
                      const SizedBox(height: 12),
                      _buildManagementStats(statsAsync, reportsAsync),
                      const SizedBox(height: 24),

                      // Collection Calendar ("Calendrier des jours de collecte")
                      _buildSectionTitle('Calendrier des tournées de collecte'),
                      const SizedBox(height: 4),
                      Text(
                        'Consultez vos passages et suivez la collecte auprès de vos ménages abonnés.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.getTextSecondaryColor(context),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildCollectionCalendar(clientsAsync),
                      const SizedBox(height: 24),

                      // Quick Operations Card
                      _buildQuickActions(reportsAsync, clientsAsync, collectorsAsync),
                      const SizedBox(height: 24),

                      // Signalements récents de la commune
                      _buildSectionTitle('Signalements récents de la commune'),
                      const SizedBox(height: 12),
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

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Espace Entreprise PME',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.getTextSecondaryColor(context),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Tableau de bord',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.getTextPrimaryColor(context),
                ),
              ),
            ],
          ),
          Row(
            children: [
              const NotificationBadgeIcon(
                targetRoute: '/pme_notifications',
              ),
              IconButton(
                icon: Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: AppColors.getTextPrimaryColor(context),
                ),
                tooltip: 'Messages',
                onPressed: () => context.push('/conversations'),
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
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem<String>(
                    value: 'finances',
                    child: Row(
                      children: [
                        Icon(Icons.account_balance_wallet_outlined, color: AppColors.primary, size: 20),
                        SizedBox(width: 12),
                        Text(
                          'Gérer mes finances',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'clients',
                    child: Row(
                      children: [
                        Icon(Icons.people_alt_outlined, color: AppColors.primary, size: 20),
                        SizedBox(width: 12),
                        Text(
                          'Gérer mes abonnés',
                          style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                        ),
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

  /// Alert banner for today's collections
  Widget _buildCollectionAlertBanner(AsyncValue<List<PmeClient>> clientsAsync) {
    final clients = clientsAsync.value ?? [];
    final todayIndex = DateTime.now().weekday - 1;
    final todayClients = _getClientsForDay(clients, todayIndex);
    final count = todayClients.length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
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
                      : 'Aucun ramassage prévu pour aujourd\'hui',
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
            tooltip: 'Gérer mes finances',
            icon: const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
            onPressed: () => context.push('/dashboard-pme/finances'),
          ),
        ],
      ),
    );
  }

  /// Management statistics cards
  Widget _buildManagementStats(AsyncValue<PmeStats> statsAsync, AsyncValue<List<WasteReport>> reportsAsync) {
    final stats = statsAsync.value;
    final reports = reportsAsync.value ?? [];
    final totalPrestations = reports.length;
    final pendingReports = reports.where((r) => r.status == 'reçu' || r.status == 'recu').length;

    return Row(
      children: [
        Expanded(
          child: _buildManagementCard(
            label: 'Clients abonnés',
            value: stats != null ? '${stats.activeClients}' : '0',
            icon: Icons.people_outline,
            badge: stats != null && stats.newSubscribersThisMonth > 0 ? '+${stats.newSubscribersThisMonth} ce mois' : null,
            badgeColor: AppColors.primary,
            onTap: () => context.go('/dashboard-pme/clients'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildManagementCard(
            label: 'Prestations reçues',
            value: '$totalPrestations',
            icon: Icons.assignment_turned_in_outlined,
            badge: pendingReports > 0 ? '$pendingReports à traiter' : 'À jour',
            badgeColor: pendingReports > 0 ? const Color(0xFFE65100) : const Color(0xFF2E7D32),
            onTap: () => context.push('/dashboard-pme/signalements'),
          ),
        ),
      ],
    );
  }

  Widget _buildManagementCard({
    required String label,
    required String value,
    required IconData icon,
    String? badge,
    Color? badgeColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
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
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: (badgeColor ?? AppColors.primary).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      badge,
                      style: TextStyle(
                        color: badgeColor ?? AppColors.primary,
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
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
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

  /// Partitions clients across week days deterministically based on their ID or index
  List<PmeClient> _getClientsForDay(List<PmeClient> clients, int dayIndex) {
    if (clients.isEmpty) return [];
    // Distribute clients across Monday to Saturday (indices 0..5), Sunday usually rest
    if (dayIndex == 6) return []; // Dimanche repos
    return clients.where((c) {
      final hash = c.id.hashCode.abs();
      // Most clients have 2 collection days a week: (day) and (day+3)%6
      final day1 = hash % 6;
      final day2 = (day1 + 3) % 6;
      return dayIndex == day1 || dayIndex == day2;
    }).toList();
  }

  /// Collection Calendar widget with day selector & clients list
  Widget _buildCollectionCalendar(AsyncValue<List<PmeClient>> clientsAsync) {
    return clientsAsync.when(
      data: (clients) {
        final currentDayClients = _getClientsForDay(clients, _selectedDayIndex);

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Day selector tabs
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
                            color: isSelected ? AppColors.primary : Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : (isToday ? AppColors.primary.withValues(alpha: 0.5) : Colors.grey.shade200),
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                _weekDays[index].substring(0, 3).toUpperCase(),
                                style: TextStyle(
                                  color: isSelected ? Colors.white : Colors.grey.shade700,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isSelected ? Colors.white.withValues(alpha: 0.25) : Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '$dayClientsCount',
                                  style: TextStyle(
                                    color: isSelected ? Colors.white : Colors.grey.shade800,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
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
              const Divider(height: 1, thickness: 0.5),

              // Clients scheduled for this day
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Passage prévu : ${_weekDays[_selectedDayIndex]}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    Text(
                      '${currentDayClients.length} client(s)',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),

              if (currentDayClients.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.event_available_outlined, size: 40, color: Colors.grey.shade300),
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
                  separatorBuilder: (_, __) => const Divider(height: 1, indent: 56, thickness: 0.5),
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
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      error: (err, _) => Text('Erreur: $err'),
    );
  }

  Widget _buildQuickActions(AsyncValue<List<WasteReport>> reportsAsync, AsyncValue<List<PmeClient>> clientsAsync, AsyncValue<List<PmeCollector>> collectorsAsync) {
    final reports = reportsAsync.value ?? [];
    final pendingCount = reports.where((r) {
      final s = r.status.toLowerCase();
      return s == 'reçu' || s == 'recu' || s == 'acceptée' || s == 'accepté';
    }).length;
    final clientsCount = clientsAsync.value?.length ?? 0;
    final collectorsCount = collectorsAsync.value?.length ?? 0;

    return Column(
      children: [
        Row(
          children: [
            // Action: Signalements de la commune
            Expanded(
              child: _buildActionTile(
                title: 'Signalements',
                subtitle: '$pendingCount en attente',
                icon: Icons.assignment_outlined,
                badgeCount: pendingCount,
                onTap: () => context.push('/dashboard-pme/signalements'),
              ),
            ),
            const SizedBox(width: 12),
            // Action: Carte des collectes
            Expanded(
              child: _buildActionTile(
                title: 'Carte collectes',
                subtitle: 'Points GPS',
                icon: Icons.map_outlined,
                onTap: () => context.go('/dashboard-pme/carte'),
              ),
            ),
            const SizedBox(width: 12),
            // Action: Clients
            Expanded(
              child: _buildActionTile(
                title: 'Mes Abonnés',
                subtitle: '$clientsCount ménages',
                icon: Icons.people_outline,
                onTap: () => context.go('/dashboard-pme/clients'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            // Action: Collecteurs
            Expanded(
              child: _buildActionTile(
                title: 'Mes Collecteurs',
                subtitle: '$collectorsCount dans l’équipe',
                icon: Icons.groups_outlined,
                onTap: () => context.push('/dashboard-pme/collecteurs'),
              ),
            ),
            const Expanded(child: SizedBox.shrink()),
            const Expanded(child: SizedBox.shrink()),
          ],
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
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.getSurfaceColor(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.getBorderColor(context)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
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
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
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
            border: Border.all(color: AppColors.getBorderColor(context)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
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
                        '${r.category[0].toUpperCase()}${r.category.substring(1)} • ${r.commune ?? 'Labé Centre'}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      subtitle: Text(
                        r.address ?? 'Position signalée • $dateStr',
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
                        context.push('/dashboard-pme/signalements/details', extra: r);
                      },
                    ),
                    if (!isLast) Divider(height: 1, indent: 64, color: AppColors.getBorderColor(context)),
                  ],
                );
              }),
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextButton(
                  onPressed: () => context.push('/dashboard-pme/signalements'),
                  child: const Text('Voir tous les signalements', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      error: (err, _) => Text('Erreur: $err'),
    );
  }

  Widget _buildStatusPill(String status) {
    Color bg;
    Color fg;
    // Correctif V2 : « RÉCUPÉRÉ_USINE » affiché tel quel sur l'accueil
    // (défaut = status.toUpperCase()). Libellé français désormais.
    String label = FrenchLabels.status(status).toUpperCase();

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
        border: Border.all(color: AppColors.getBorderColor(context)),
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
