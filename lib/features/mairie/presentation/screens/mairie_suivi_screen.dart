import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/french_labels.dart';
import '../providers/mairie_providers.dart';

class MairieSuiviScreen extends ConsumerStatefulWidget {
  const MairieSuiviScreen({super.key});

  @override
  ConsumerState<MairieSuiviScreen> createState() => _MairieSuiviScreenState();
}

class _MairieSuiviScreenState extends ConsumerState<MairieSuiviScreen> {
  String _selectedFilter = 'all'; // 'all', 'recu', 'en_cours', 'collectee'
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matchesFilter(Map<String, dynamic> report) {
    final status = (report['status'] ?? '').toString().toLowerCase();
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

  bool _matchesSearch(Map<String, dynamic> report) {
    if (_searchQuery.trim().isEmpty) return true;
    final q = _searchQuery.toLowerCase();
    final category = (report['category'] ?? '').toString().toLowerCase();
    final loc = report['location'] as Map<String, dynamic>? ?? {};
    final address = (loc['address'] ?? report['location_address'] ?? '').toString().toLowerCase();
    final commune = (loc['commune'] ?? '').toString().toLowerCase();
    final quartier = (loc['quartier'] ?? '').toString().toLowerCase();

    final citizen = report['citizen'] as Map<String, dynamic>? ?? {};
    final citizenName = (citizen['name'] ?? '').toString().toLowerCase();

    return category.contains(q) || address.contains(q) || commune.contains(q) || quartier.contains(q) || citizenName.contains(q);
  }

  void _showReportDetails(BuildContext context, Map<String, dynamic> report) {
    final loc = report['location'] as Map<String, dynamic>? ?? {};
    final address = (loc['address'] ?? report['location_address'] ?? 'Adresse non précisée').toString();
    final commune = (loc['commune'] ?? '').toString();
    final quartier = (loc['quartier'] ?? '').toString();

    final citizen = report['citizen'] as Map<String, dynamic>? ?? {};
    final citizenName = (citizen['name'] ?? 'Citoyen').toString();
    final citizenPhone = citizen['phone']?.toString();

    final pme = report['assignedPME'] as Map<String, dynamic>? ?? {};
    final pmeName = (pme['name'] ?? 'PME non assignée').toString();

    final photos = (report['photos'] is List) ? List<String>.from(report['photos']) : <String>[];
    final hasPhoto = photos.isNotEmpty && photos.first.startsWith('http');

    final dateStr = report['createdAt']?.toString() ?? report['createdat']?.toString();
    DateTime? dt;
    if (dateStr != null) dt = DateTime.tryParse(dateStr);
    final formattedDate = dt != null
        ? '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} à ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}'
        : 'Récemment';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.getSurfaceColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (BuildContext ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.85,
          maxChildSize: 0.95,
          minChildSize: 0.5,
          expand: false,
          builder: (_, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Header with category and status
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Déchet ${(report['category'] ?? 'Déchets').toString().toUpperCase()}',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      _buildStatusBadge(report['status']?.toString() ?? 'reçu'),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Waste Photo Display (High Resolution)
                  Container(
                    height: 220,
                    decoration: BoxDecoration(
                      color: AppColors.getBackgroundColor(context),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.getBorderColor(context)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      image: hasPhoto
                          ? DecorationImage(
                              image: NetworkImage(photos.first),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: !hasPhoto
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.photo_outlined, size: 44, color: AppColors.primary),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Aucune photo jointe',
                                  style: TextStyle(fontSize: 13, color: AppColors.getTextSecondaryColor(context)),
                                ),
                              ],
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 20),

                  // Citizen Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.getBackgroundColor(context),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.getBorderColor(context)),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                          child: const Icon(Icons.person_outline, color: AppColors.primary),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Citoyen émetteur', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                              Text(
                                citizenName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                              ),
                              if (citizenPhone != null && citizenPhone.isNotEmpty)
                                Text(citizenPhone, style: TextStyle(fontSize: 13, color: AppColors.getTextSecondaryColor(context))),
                            ],
                          ),
                        ),
                        if (citizenPhone != null && citizenPhone.isNotEmpty)
                          IconButton(
                            icon: const Icon(Icons.copy, color: AppColors.primary, size: 20),
                            tooltip: 'Copier le numéro',
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: citizenPhone));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Numéro copié !'),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Location Details Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.getBackgroundColor(context),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.getBorderColor(context)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildModalRow(Icons.place_outlined, 'Localisation', address),
                        if (commune.isNotEmpty || quartier.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _buildModalRow(Icons.map_outlined, 'Commune / Quartier', '$commune ${quartier.isNotEmpty ? "• $quartier" : ""}'),
                        ],
                        const SizedBox(height: 12),
                        _buildModalRow(Icons.flag_outlined, 'Priorité', (report['priority'] ?? 'Moyenne').toString().toUpperCase()),
                        const SizedBox(height: 12),
                        _buildModalRow(Icons.scale_outlined, 'Volume estimé', (report['size'] ?? 'Moyen').toString()),
                        const SizedBox(height: 12),
                        _buildModalRow(Icons.access_time_outlined, 'Date d\'enregistrement', formattedDate),
                        const SizedBox(height: 12),
                        _buildModalRow(Icons.business_outlined, 'PME d\'intervention', pmeName),
                        if (report['description'] != null && report['description'].toString().isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Divider(height: 1, color: AppColors.getBorderColor(context)),
                          const SizedBox(height: 14),
                          const Text('Précisions citoyen :', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                          const SizedBox(height: 4),
                          Text(
                            report['description'].toString(),
                            style: TextStyle(fontSize: 13, color: AppColors.getTextSecondaryColor(context), height: 1.4),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        elevation: 0,
                      ),
                      child: const Text('Fermer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildModalRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(mairieRecentReportsProvider);
    final profileAsync = ref.watch(mairieProfileProvider);

    final communeName = profileAsync.value?['commune'] ?? 'votre commune';

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Signalements Citoyens', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            Text(
              'Mairie de $communeName',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: AppColors.getTextSecondaryColor(context)),
            ),
          ],
        ),
        backgroundColor: AppColors.getBackgroundColor(context),
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(mairieRecentReportsProvider),
            tooltip: 'Rafraîchir',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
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
                    hintText: 'Rechercher (quartier, déchet, citoyen)...',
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
            ),

            // Filter Chips
            _buildFilterChips(reportsAsync.value ?? []),

            // Reports List
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () async => ref.invalidate(mairieRecentReportsProvider),
                child: reportsAsync.when(
                  data: (reports) {
                    final filtered = reports.where((r) => _matchesFilter(r) && _matchesSearch(r)).toList();

                    if (filtered.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(22),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.08),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.check_circle_outline, size: 52, color: AppColors.primary),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Aucun signalement trouvé',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Les signalements citoyens de votre commune ($communeName) apparaîtront automatiquement ici avec leurs photos.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 13, color: AppColors.getTextSecondaryColor(context)),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final report = filtered[index];
                        return _buildReportItem(context, report);
                      },
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
                  error: (err, _) => Center(child: Text('Erreur: $err')),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips(List<Map<String, dynamic>> allReports) {
    int countAll = allReports.length;
    int countRecu = allReports.where((r) {
      final s = (r['status'] ?? '').toString().toLowerCase();
      return s == 'reçu' || s == 'recu';
    }).length;
    int countEnCours = allReports.where((r) {
      final s = (r['status'] ?? '').toString().toLowerCase();
      return s == 'acceptée' || s == 'accepté' || s == 'en route' || s == 'en_route';
    }).length;
    int countCollectee = allReports.where((r) {
      final s = (r['status'] ?? '').toString().toLowerCase();
      return s == 'collectée' || s == 'collecté';
    }).length;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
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

  Widget _buildReportItem(BuildContext context, Map<String, dynamic> report) {
    final loc = report['location'] as Map<String, dynamic>? ?? {};
    final address = (loc['address'] ?? report['location_address'] ?? 'Localisation non précisée').toString();
    final quartier = (loc['quartier'] ?? '').toString();

    final citizen = report['citizen'] as Map<String, dynamic>? ?? {};
    final citizenName = (citizen['name'] ?? 'Citoyen').toString();

    final photos = (report['photos'] is List) ? List<String>.from(report['photos']) : <String>[];
    final hasPhoto = photos.isNotEmpty && photos.first.startsWith('http');

    final status = (report['status'] ?? 'reçu').toString();
    final priority = (report['priority'] ?? 'moyenne').toString();

    return GestureDetector(
      onTap: () => _showReportDetails(context, report),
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
                // Thumbnail with image or fallback icon
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
                    image: hasPhoto
                        ? DecorationImage(
                            image: NetworkImage(photos.first),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: !hasPhoto
                      ? const Icon(Icons.recycling_rounded, color: AppColors.primary, size: 28)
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
                              'Déchet ${(report['category'] ?? 'Déchets').toString().toUpperCase()}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          _buildStatusBadge(status),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.person_outline, size: 14, color: AppColors.textSecondary),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              citizenName,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.place_outlined, size: 14, color: AppColors.primary),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              quartier.isNotEmpty ? '$quartier • $address' : address,
                              style: TextStyle(fontSize: 12, color: AppColors.getTextSecondaryColor(context)),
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
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildPriorityPill(priority),
                const Row(
                  children: [
                    Text('Voir détails & photo', style: TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600)),
                    SizedBox(width: 2),
                    Icon(Icons.chevron_right, size: 16, color: AppColors.primary),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bg;
    Color fg;
    // Correctif V2 : « RÉCUPÉRÉ_USINE » affiché tel quel (défaut =
    // status.toUpperCase()). Libellé français désormais.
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
        label = 'PRIS EN CHARGE';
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
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Text(label, style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.bold)),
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
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(
        priority.toUpperCase(),
        style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}
