import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/models/pme_models.dart';
import '../providers/pme_providers.dart';

class PmeSignalementsScreen extends ConsumerStatefulWidget {
  const PmeSignalementsScreen({super.key});

  @override
  ConsumerState<PmeSignalementsScreen> createState() => _PmeSignalementsScreenState();
}

class _PmeSignalementsScreenState extends ConsumerState<PmeSignalementsScreen> {
  String _selectedFilter = 'all'; // 'all', 'recu', 'en_cours', 'collectee'
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matchesFilter(WasteReport report) {
    final status = report.status.toLowerCase();
    switch (_selectedFilter) {
      case 'recu':
        return status == 'reçu' || status == 'recu';
      case 'en_cours':
        return status == 'acceptée' || status == 'accepté' || status == 'en route' || status == 'en_route';
      case 'collectee':
        return status == 'collectée' || status == 'collecté';
      default:
        return true;
    }
  }

  bool _matchesSearch(WasteReport report) {
    if (_searchQuery.trim().isEmpty) return true;
    final q = _searchQuery.toLowerCase();
    final address = (report.address ?? '').toLowerCase();
    final commune = (report.commune ?? '').toLowerCase();
    final quartier = (report.quartier ?? '').toLowerCase();
    final category = report.category.toLowerCase();
    final citizen = (report.citizenName ?? '').toLowerCase();
    return address.contains(q) || commune.contains(q) || quartier.contains(q) || category.contains(q) || citizen.contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(wasteReportsProvider);

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            _buildSearchBar(),
            _buildFilterChips(reportsAsync.value ?? []),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(wasteReportsProvider);
                  try {
                    await ref.read(wasteReportsProvider.future);
                  } catch (_) {}
                },
                color: AppColors.primary,
                child: reportsAsync.when(
                  data: (reports) {
                    final filtered = reports.where((r) => _matchesFilter(r) && _matchesSearch(r)).toList();

                    if (filtered.isEmpty) {
                      return _buildEmptyState();
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final report = filtered[index];
                        return _buildReportCard(context, report);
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
                          Text('Erreur de chargement: $err', textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () => ref.invalidate(wasteReportsProvider),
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
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
                onPressed: () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  } else {
                    context.go('/dashboard-pme');
                  }
                },
              ),
              const SizedBox(width: 4),
              const Text(
                'Signalements',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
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
            hintText: 'Rechercher (commune, quartier, déchet)...',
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

  Widget _buildFilterChips(List<WasteReport> allReports) {
    int countAll = allReports.length;
    int countRecu = allReports.where((r) => r.status.toLowerCase() == 'reçu' || r.status.toLowerCase() == 'recu').length;
    int countEnCours = allReports.where((r) {
      final s = r.status.toLowerCase();
      return s == 'acceptée' || s == 'accepté' || s == 'en route' || s == 'en_route';
    }).length;
    int countCollectee = allReports.where((r) {
      final s = r.status.toLowerCase();
      return s == 'collectée' || s == 'collecté';
    }).length;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          _buildChip('all', 'Tous', countAll),
          const SizedBox(width: 8),
          _buildChip('recu', 'À traiter', countRecu),
          const SizedBox(width: 8),
          _buildChip('en_cours', 'En cours', countEnCours),
          const SizedBox(width: 8),
          _buildChip('collectee', 'Collectés', countCollectee),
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

  Widget _buildReportCard(BuildContext context, WasteReport report) {
    final formattedDate = DateFormat('dd MMM, HH:mm', 'fr_FR').format(report.createdAt);
    final locationText = [
      if (report.quartier != null && report.quartier!.isNotEmpty) report.quartier,
      if (report.commune != null && report.commune!.isNotEmpty) report.commune,
    ].join(', ');

    return GestureDetector(
      onTap: () {
        final currentLoc = GoRouterState.of(context).matchedLocation;
        if (currentLoc.contains('interventions')) {
          context.push('/dashboard-pme/interventions/details', extra: report);
        } else {
          context.push('/dashboard-pme/signalements/details', extra: report);
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon or photo thumbnail
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
                    image: (report.photos.isNotEmpty && report.photos.first.startsWith('http'))
                        ? DecorationImage(image: NetworkImage(report.photos.first), fit: BoxFit.cover)
                        : null,
                  ),
                  child: (report.photos.isEmpty || !report.photos.first.startsWith('http'))
                      ? const Icon(Icons.recycling_rounded, color: AppColors.primary, size: 26)
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Déchet: ${report.category[0].toUpperCase()}${report.category.substring(1)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: AppColors.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          _buildStatusBadge(context, report.status),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 14, color: AppColors.primary),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              locationText.isNotEmpty ? locationText : (report.address ?? 'Zone locale'),
                              style: TextStyle(
                                color: AppColors.getTextSecondaryColor(context),
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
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
            if (report.description != null && report.description!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.getBackgroundColor(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  report.description!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.getTextSecondaryColor(context),
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildPriorityPill(report.priority),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.getBackgroundColor(context),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Taille: ${report.size}',
                        style: TextStyle(fontSize: 11, color: AppColors.getTextSecondaryColor(context)),
                      ),
                    ),
                  ],
                ),
                Text(
                  formattedDate,
                  style: TextStyle(
                    color: AppColors.getTextSecondaryColor(context).withValues(alpha: 0.8),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriorityPill(String priority) {
    Color bg;
    Color fg;
    switch (priority.toLowerCase()) {
      case 'urgente':
        bg = const Color(0xFFFFEBEE);
        fg = const Color(0xFFD32F2F);
        break;
      case 'haute':
        bg = const Color(0xFFFFF3E0);
        fg = const Color(0xFFE65100);
        break;
      case 'faible':
        bg = const Color(0xFFF1F8E9);
        fg = const Color(0xFF558B2F);
        break;
      default:
        bg = const Color(0xFFE3F2FD);
        fg = const Color(0xFF1976D2);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        priority.toUpperCase(),
        style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildStatusBadge(BuildContext context, String status) {
    Color bgColor;
    Color textColor;
    String label = status.toUpperCase();

    switch (status.toLowerCase()) {
      case 'reçu':
      case 'recu':
        bgColor = const Color(0xFFE3F2FD);
        textColor = const Color(0xFF1976D2);
        label = 'REÇU';
        break;
      case 'acceptée':
      case 'accepté':
        bgColor = const Color(0xFFFFF8E1);
        textColor = const Color(0xFFF57F17);
        label = 'ACCEPTÉ';
        break;
      case 'en route':
      case 'en_route':
        bgColor = const Color(0xFFF3E5F5);
        textColor = const Color(0xFF7B1FA2);
        label = 'EN ROUTE';
        break;
      case 'collectée':
      case 'collecté':
        bgColor = const Color(0xFFE8F5E9);
        textColor = const Color(0xFF2E7D32);
        label = 'COLLECTÉ';
        break;
      default:
        bgColor = AppColors.getBackgroundColor(context);
        textColor = AppColors.getTextSecondaryColor(context);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_outline, size: 54, color: AppColors.primary),
            ),
            const SizedBox(height: 18),
            const Text(
              'Aucun signalement trouvé',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              'Les nouveaux signalements citoyens de votre commune apparaîtront automatiquement ici.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.getTextSecondaryColor(context)),
            ),
          ],
        ),
      ),
    );
  }
}
