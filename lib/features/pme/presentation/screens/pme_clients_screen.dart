import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/pme_providers.dart';
import '../../domain/models/pme_models.dart';

class PmeClientsScreen extends ConsumerStatefulWidget {
  const PmeClientsScreen({super.key});

  @override
  ConsumerState<PmeClientsScreen> createState() => _PmeClientsScreenState();
}

class _PmeClientsScreenState extends ConsumerState<PmeClientsScreen> {
  String _selectedFilter = 'all'; // 'all', 'a_jour', 'en_retard', 'non_paye'
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matchesFilter(PmeClient client) {
    switch (_selectedFilter) {
      case 'a_jour':
        return client.paymentStatus == 'A jour';
      case 'en_retard':
        return client.paymentStatus == 'En retard';
      case 'non_paye':
        return client.paymentStatus == 'Non payé';
      default:
        return true;
    }
  }

  bool _matchesSearch(PmeClient client) {
    if (_searchQuery.trim().isEmpty) return true;
    final q = _searchQuery.toLowerCase();
    final name = client.name.toLowerCase();
    final phone = (client.phone ?? '').toLowerCase();
    final address = (client.address ?? '').toLowerCase();
    return name.contains(q) || phone.contains(q) || address.contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final clientsAsync = ref.watch(pmeClientsProvider);
    final statsAsync = ref.watch(pmeStatsProvider);

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            _buildSearchBar(),
            _buildFilterChips(clientsAsync.value ?? []),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(pmeClientsProvider);
                  ref.invalidate(pmeStatsProvider);
                  try {
                    await Future.wait([
                      ref.read(pmeClientsProvider.future),
                      ref.read(pmeStatsProvider.future),
                    ]);
                  } catch (_) {}
                },
                color: AppColors.primary,
                child: clientsAsync.when(
                  data: (clients) {
                    final filtered = clients.where((c) => _matchesFilter(c) && _matchesSearch(c)).toList();

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      itemCount: filtered.length + 1, // +1 for the stats card
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return statsAsync.maybeWhen(
                            data: (stats) => _buildStatsCard(stats),
                            orElse: () => const SizedBox.shrink(),
                          );
                        }
                        final client = filtered[index - 1];
                        return _buildClientCard(context, client);
                      },
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
                  error: (err, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.error_outline, size: 48, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          Text('Erreur: $err', textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () => ref.invalidate(pmeClientsProvider),
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                            child: const Text('Réessayer', style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Gestion des Abonnés',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          IconButton(
            onPressed: () => context.push('/pme_notifications'),
            icon: FaIcon(FontAwesomeIcons.bell, color: AppColors.getTextPrimaryColor(context), size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.getSurfaceColor(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.getBorderColor(context)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (val) => setState(() => _searchQuery = val),
          decoration: InputDecoration(
            hintText: 'Rechercher un abonné (nom, quartier, tél)...',
            hintStyle: TextStyle(color: AppColors.getTextSecondaryColor(context), fontSize: 13),
            prefixIcon: const Icon(Icons.search, color: AppColors.primary, size: 20),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips(List<PmeClient> allClients) {
    int countAll = allClients.length;
    int countAJour = allClients.where((c) => c.paymentStatus == 'A jour').length;
    int countEnRetard = allClients.where((c) => c.paymentStatus == 'En retard').length;
    int countNonPaye = allClients.where((c) => c.paymentStatus == 'Non payé').length;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          _buildChip('all', 'Tous', countAll),
          const SizedBox(width: 8),
          _buildChip('a_jour', 'À jour', countAJour),
          const SizedBox(width: 8),
          _buildChip('en_retard', 'En retard', countEnRetard),
          const SizedBox(width: 8),
          _buildChip('non_paye', 'Non payé', countNonPaye),
        ],
      ),
    );
  }

  Widget _buildChip(String key, String label, int count) {
    final isSelected = _selectedFilter == key;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => setState(() => _selectedFilter = key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.getSurfaceColor(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.getBorderColor(context),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : AppColors.getTextPrimaryColor(context),
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 13,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected ? Colors.white.withValues(alpha: 0.25) : AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  color: isSelected ? Colors.white : AppColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsCard(PmeStats stats) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildStatItem('Clients actifs', '${stats.activeClients}', Colors.white),
          Container(width: 1, height: 42, color: Colors.white.withValues(alpha: 0.3), margin: const EdgeInsets.symmetric(horizontal: 16)),
          _buildStatItem('Revenus mensuels', '${NumberFormat('#,###', 'fr_FR').format(stats.monthlyRevenue)} GNF', Colors.white),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: color.withValues(alpha: 0.85), fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildClientCard(BuildContext context, PmeClient client) {
    final lastPayStr = client.lastPaymentDate != null
        ? DateFormat('dd/MM/yyyy', 'fr_FR').format(client.lastPaymentDate!)
        : "Aucun versement";

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    child: Text(
                      client.name.isNotEmpty ? client.name[0].toUpperCase() : 'C',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 16),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        client.name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                      ),
                      if (client.phone != null && client.phone!.isNotEmpty)
                        Text(
                          client.phone!,
                          style: TextStyle(fontSize: 12, color: AppColors.getTextSecondaryColor(context)),
                        ),
                    ],
                  ),
                ],
              ),
              _buildStatusBadge(context, client.paymentStatus),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: AppColors.getBorderColor(context)),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.home_outlined, size: 16, color: AppColors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  client.address ?? 'Commune Ratoma • Adresse non précisée',
                  style: TextStyle(color: AppColors.getTextSecondaryColor(context), fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${NumberFormat('#,###', 'fr_FR').format(client.monthlyRate)} GNF / mois',
                style: const TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.bold),
              ),
              Row(
                children: [
                  Icon(Icons.calendar_today_outlined, size: 13, color: AppColors.getTextSecondaryColor(context)),
                  const SizedBox(width: 4),
                  Text(
                    'Paiement: $lastPayStr',
                    style: TextStyle(color: AppColors.getTextSecondaryColor(context), fontSize: 11),
                  ),
                  if (client.phone != null && client.phone!.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.phone_outlined, size: 18, color: AppColors.primary),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      tooltip: 'Copier le numéro',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: client.phone!));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Numéro de ${client.name} copié (${client.phone})'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(BuildContext context, String status) {
    Color bgColor;
    Color textColor;

    switch (status) {
      case 'A jour':
        bgColor = const Color(0xFFE8F5E9);
        textColor = const Color(0xFF2E7D32);
        break;
      case 'En retard':
        bgColor = const Color(0xFFFFF3E0);
        textColor = const Color(0xFFE65100);
        break;
      case 'Non payé':
        bgColor = const Color(0xFFFFEBEE);
        textColor = const Color(0xFFC62828);
        break;
      default:
        bgColor = AppColors.getBackgroundColor(context);
        textColor = AppColors.getTextSecondaryColor(context);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status,
        style: TextStyle(color: textColor, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }
}
