import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../widgets/voice_note_player.dart';

/// Détail d'un signalement citoyen : tracker d'avancement en 4 étapes
/// (Reçu → Pris en charge → En route → Collecté), photo, informations
/// et PME en charge. Les données arrivent via `extra` (map renvoyée par
/// `GET /api/reports/my-reports`).
class CitoyenReportDetailScreen extends ConsumerWidget {
  final Map<String, dynamic> report;

  const CitoyenReportDetailScreen({super.key, required this.report});

  int _getStatusStep(String status) {
    switch (status.toLowerCase()) {
      case 'reçu':
      case 'recu':
        return 0;
      case 'acceptée':
      case 'accepté':
        return 1;
      case 'en route':
      case 'en_route':
        return 2;
      case 'collectée':
      case 'collecté':
      case 'livrée_ztt':
      case 'tri_effectué':
      case 'disponible_matière':
      case 'récupéré_usine':
      case 'recupere_usine':
        return 3;
      default:
        return 0;
    }
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'reçu':
      case 'recu':
        return 'Reçu';
      case 'acceptée':
      case 'accepté':
        return 'Pris en charge';
      case 'en route':
      case 'en_route':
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

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'Date inconnue';
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString();
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/$y à $h:$min';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = (report['status'] ?? 'reçu').toString();
    final statusLower = status.toLowerCase();
    final category = (report['category'] ?? 'Déchet').toString();
    final size = (report['size'] ?? 'Moyen').toString();
    final priority = (report['priority'] ?? 'Moyenne').toString();
    final description =
        (report['description'] ?? 'Aucune précision complémentaire fournie.').toString();
    final photos = (report['photos'] is List) ? List<String>.from(report['photos']) : <String>[];
    final createdAt = DateTime.tryParse((report['createdAt'] ?? '').toString())?.toLocal();

    final loc = report['location'];
    final address = (loc is Map ? loc['address'] : null)?.toString() ??
        (report['location_address'] ?? report['address'] ?? 'Zone locale').toString();
    final commune = (loc is Map ? loc['commune'] : null)?.toString() ??
        (report['location_commune'] ?? report['commune'] ?? '').toString();
    final quartier = (loc is Map ? loc['quartier'] : null)?.toString() ??
        (report['location_quartier'] ?? report['quartier'] ?? '').toString();

    final pme = report['assignedPME'];
    String? pmeId;
    String? pmeName;
    String? pmePhone;
    if (pme is Map) {
      pmeId = (pme['_id'] ?? pme['id'])?.toString();
      pmeName = (pme['pmeInfo'] is Map
              ? (pme['pmeInfo']['businessName'] as String?)
              : null) ??
          (pme['name'] as String?);
      pmePhone = (pme['phone'] as String?);
    }

    final voiceNoteUrl =
        (report['voiceNoteUrl'] ?? report['voice_note_url'])?.toString();
    final voiceNoteDuration =
        (report['voiceNoteDuration'] ?? report['voice_note_duration'] as num?)?.toInt() ?? 0;

    final isClosed = statusLower == 'rejetée' ||
        statusLower == 'rejeté' ||
        statusLower == 'annulée' ||
        statusLower == 'annulé';
    final isBeyondCollection = statusLower == 'livrée_ztt' ||
        statusLower == 'tri_effectué' ||
        statusLower == 'disponible_matière' ||
        statusLower == 'récupéré_usine' ||
        statusLower == 'recupere_usine';
    final currentStep = _getStatusStep(status);

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text(
          'Détail du signalement',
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
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isClosed)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEBEE),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFD32F2F).withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.cancel_outlined, color: Color(0xFFD32F2F)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Signalement ${_statusLabel(status).toLowerCase()}',
                        style: const TextStyle(
                          color: Color(0xFFD32F2F),
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              _buildPipelineCard(context, currentStep),
            if (isBeyondCollection) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFF4CAF50).withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.recycling_outlined, color: Color(0xFF2E7D32)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Déchets ${_statusLabel(status).toLowerCase()} — le tri et la valorisation continuent au centre ZTT puis à l\u2019usine.',
                        style: const TextStyle(
                          color: Color(0xFF2E7D32),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            _buildPhotoCard(context, photos, category),
            const SizedBox(height: 20),
            _buildInfoCard(
              context,
              category: category,
              size: size,
              priority: priority,
              address: address,
              commune: commune,
              quartier: quartier,
              dateLabel: _formatDate(createdAt),
              description: description,
              statusLabel: _statusLabel(status),
              voiceNoteUrl: voiceNoteUrl,
              voiceNoteDuration: voiceNoteDuration,
            ),
            const SizedBox(height: 20),
            _buildPmeCard(context, pmeName: pmeName, pmePhone: pmePhone),
            if (pmeId != null && pmeId.isNotEmpty && pmeName != null) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => context.push(
                    '/chat?contactId=$pmeId&contactName=${Uri.encodeComponent(pmeName!)}&contactRole=pme',
                  ),
                  icon: const Icon(Icons.chat_bubble_outline, size: 20),
                  label: const Text(
                    'Contacter la PME',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildPipelineCard(BuildContext context, int currentStep) {
    final steps = [
      {'label': 'Reçu', 'icon': Icons.inbox_outlined},
      {'label': 'Pris en charge', 'icon': Icons.assignment_turned_in_outlined},
      {'label': 'En route', 'icon': Icons.local_shipping_outlined},
      {'label': 'Collecté', 'icon': Icons.check_circle_outlined},
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.getSurfaceColor(context),
        borderRadius: BorderRadius.circular(22),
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
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              'Suivi de votre signalement',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: steps.asMap().entries.map((entry) {
              final stepIndex = entry.key;
              final step = entry.value;
              final isPassed = stepIndex <= currentStep;
              final isCurrent = stepIndex == currentStep;

              return Expanded(
                child: Column(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isCurrent
                            ? AppColors.primary
                            : (isPassed
                                ? AppColors.primary.withValues(alpha: 0.15)
                                : AppColors.getBackgroundColor(context)),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isPassed
                              ? AppColors.primary
                              : AppColors.getBorderColor(context),
                          width: isCurrent ? 2 : 1.5,
                        ),
                      ),
                      child: Icon(
                        step['icon'] as IconData,
                        size: 16,
                        color: isCurrent
                            ? Colors.white
                            : (isPassed
                                ? AppColors.primary
                                : AppColors.getTextSecondaryColor(context)),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      step['label'] as String,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight:
                            isCurrent ? FontWeight.bold : FontWeight.w500,
                        color: isCurrent
                            ? AppColors.primary
                            : AppColors.getTextSecondaryColor(context),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoCard(BuildContext context, List<String> photos, String category) {
    final hasPhoto = photos.isNotEmpty && photos.first.startsWith('http');

    return Container(
      height: 220,
      decoration: BoxDecoration(
        color: AppColors.getSurfaceColor(context),
        borderRadius: BorderRadius.circular(24),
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
                    child: const Icon(
                      Icons.delete_sweep_outlined,
                      size: 48,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Catégorie: ${category.toUpperCase()}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Aucune image jointe',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.getTextSecondaryColor(context),
                    ),
                  ),
                ],
              ),
            )
          : null,
    );
  }

  Widget _buildInfoCard(
    BuildContext context, {
    required String category,
    required String size,
    required String priority,
    required String address,
    required String commune,
    required String quartier,
    required String dateLabel,
    required String description,
    required String statusLabel,
    String? voiceNoteUrl,
    required int voiceNoteDuration,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.getSurfaceColor(context),
        borderRadius: BorderRadius.circular(22),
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
              Expanded(
                child: Text(
                  'Déchet ${category.toUpperCase()}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              _buildPriorityBadge(priority),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.flag_outlined, size: 16, color: AppColors.primary),
              const SizedBox(width: 6),
              Text(
                'Statut : $statusLabel',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: AppColors.getBorderColor(context)),
          const SizedBox(height: 16),
          _buildDetailRow(
            context,
            Icons.place_outlined,
            'Localisation',
            [
              address,
              if (quartier.isNotEmpty) 'Quartier: $quartier',
              if (commune.isNotEmpty) 'Commune: $commune',
            ].join(' • '),
          ),
          const SizedBox(height: 14),
          _buildDetailRow(context, Icons.scale_outlined, 'Volume estimé', size),
          const SizedBox(height: 14),
          _buildDetailRow(context, Icons.access_time_outlined, 'Signalé le', dateLabel),
          const SizedBox(height: 14),
          _buildDetailRow(context, Icons.notes_outlined, 'Précisions', description),
          if (voiceNoteUrl != null && voiceNoteUrl.isNotEmpty) ...[
            const SizedBox(height: 16),
            VoiceNotePlayer(
              audioUrl: voiceNoteUrl,
              durationSeconds: voiceNoteDuration,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPmeCard(BuildContext context, {String? pmeName, String? pmePhone}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.getSurfaceColor(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.getBorderColor(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.business_outlined,
              color: AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'PME en charge',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 2),
                Text(
                  pmeName ?? 'En attente d\u2019affectation à une PME',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (pmePhone != null && pmePhone.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    pmePhone,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.getTextSecondaryColor(context),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context, IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.getTextSecondaryColor(context),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPriorityBadge(String priority) {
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Text(
        priority.toUpperCase(),
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }
}
