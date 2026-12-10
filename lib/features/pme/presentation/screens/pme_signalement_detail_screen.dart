import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/french_labels.dart';
import 'package:mobile/features/citoyen/presentation/widgets/voice_note_player.dart';
import '../../domain/models/pme_models.dart';
import '../providers/pme_providers.dart';

class PmeSignalementDetailScreen extends ConsumerStatefulWidget {
  final dynamic arguments;

  const PmeSignalementDetailScreen({super.key, this.arguments});

  @override
  ConsumerState<PmeSignalementDetailScreen> createState() => _PmeSignalementDetailScreenState();
}

class _PmeSignalementDetailScreenState extends ConsumerState<PmeSignalementDetailScreen> {
  late String _id;
  late String _category;
  late String _size;
  late String _priority;
  late String _currentStatus;
  late String _address;
  late String _commune;
  late String _quartier;
  late String _citoyenName;
  String _citoyenId = '';
  String? _citoyenPhone;
  late String _description;
  String? _voiceNoteUrl;
  int _voiceNoteDuration = 0;
  late List<String> _photos;
  late DateTime _createdAt;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _extractData();
  }

  void _extractData() {
    final arg = widget.arguments;
    if (arg is WasteReport) {
      _id = arg.id;
      _category = arg.category;
      _size = arg.size;
      _priority = arg.priority;
      _currentStatus = arg.status.toLowerCase();
      _address = arg.address ?? 'Adresse non précisée';
      _commune = arg.commune ?? '';
      _quartier = arg.quartier ?? '';
      _citoyenName = arg.citizenName ?? 'Citoyen';
      _citoyenId = arg.citizenId;
      _citoyenPhone = arg.citizenPhone;
      _description = arg.description ?? 'Aucune précision complémentaire fournie.';
      _voiceNoteUrl = arg.voiceNoteUrl;
      _voiceNoteDuration = arg.voiceNoteDuration;
      _photos = arg.photos;
      _createdAt = arg.createdAt;
    } else if (arg is Map<String, dynamic>) {
      _id = (arg['_id'] ?? arg['id'] ?? '').toString();
      _category = (arg['category'] ?? 'Déchet').toString();
      _size = (arg['size'] ?? 'Moyen').toString();
      _priority = (arg['priority'] ?? 'Moyenne').toString();
      _currentStatus = (arg['status'] ?? 'reçu').toString().toLowerCase();
      _address = (arg['address'] ?? arg['location'] ?? 'Zone locale').toString();
      _commune = (arg['commune'] ?? '').toString();
      _quartier = (arg['quartier'] ?? '').toString();
      _citoyenName = (arg['citoyen'] ?? arg['citizenName'] ?? 'Citoyen').toString();
      final citizenObj = arg['citizen'];
      _citoyenId = (citizenObj is Map
              ? (citizenObj['_id'] ?? citizenObj['id'])?.toString()
              : null) ??
          (arg['citizenId'] ?? arg['citizen_id'])?.toString() ??
          '';
      _citoyenPhone = arg['citizenPhone']?.toString() ?? arg['phone']?.toString();
      _description = (arg['description'] ?? 'Signalement citoyen enregistré.').toString();
      _voiceNoteUrl = (arg['voiceNoteUrl'] ?? arg['voice_note_url'])?.toString();
      _voiceNoteDuration = (arg['voiceNoteDuration'] ?? arg['voice_note_duration'] as num?)?.toInt() ?? 0;
      _photos = (arg['photos'] is List) ? List<String>.from(arg['photos']) : [];
      _createdAt = DateTime.now();
    } else {
      _id = '';
      _category = 'Déchet';
      _size = 'Moyen';
      _priority = 'Moyenne';
      _currentStatus = 'reçu';
      _address = 'Zone locale';
      _commune = 'Labé Centre';
      _quartier = '';
      _citoyenName = 'Citoyen';
      _citoyenPhone = null;
      _description = 'Signalement citoyen.';
      _voiceNoteUrl = null;
      _voiceNoteDuration = 0;
      _photos = [];
      _createdAt = DateTime.now();
    }
  }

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
        return 3;
      default:
        return 0;
    }
  }

  Future<void> _updateStatus(String nextStatus, String successMessage) async {
    if (_id.isEmpty) return;
    setState(() => _isUpdating = true);

    try {
      final repo = ref.read(pmeRepositoryProvider);
      await repo.updateReportStatus(_id, nextStatus);

      if (mounted) {
        setState(() {
          _currentStatus = nextStatus.toLowerCase();
          _isUpdating = false;
        });

        ref.invalidate(wasteReportsProvider);
        ref.invalidate(pmeStatsProvider);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text(successMessage)),
              ],
            ),
            backgroundColor: AppColors.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUpdating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString();
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/$y à $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    final formattedDate = _formatDate(_createdAt);
    final int currentStep = _getStatusStep(_currentStatus);

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text('Détail du signalement', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: AppColors.getBackgroundColor(context),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            onPressed: () => context.push('/pme_notifications'),
            icon: const FaIcon(FontAwesomeIcons.bell, color: AppColors.textPrimary, size: 20),
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Status Pipeline / Stepper Card
            _buildPipelineCard(currentStep),

            const SizedBox(height: 20),

            // Photo Card
            _buildPhotoCard(),

            const SizedBox(height: 20),

            // Main Info Card
            _buildInfoCard(formattedDate),

            const SizedBox(height: 20),

            // Citizen Info Card
            _buildCitizenCard(),

            if (_citoyenId.isNotEmpty) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => context.push(
                    '/chat?contactId=$_citoyenId&contactName=${Uri.encodeComponent(_citoyenName)}&contactRole=citizen',
                  ),
                  icon: const Icon(Icons.chat_bubble_outline, size: 20),
                  label: const Text(
                    'Contacter le citoyen',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary, width: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 32),

            // Action Buttons
            _buildActionSection(currentStep),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildPipelineCard(int currentStep) {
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
              'Avancement de l\'intervention',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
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
                            : (isPassed ? AppColors.primary.withValues(alpha: 0.15) : AppColors.getBackgroundColor(context)),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isPassed ? AppColors.primary : AppColors.getBorderColor(context),
                          width: isCurrent ? 2 : 1.5,
                        ),
                      ),
                      child: Icon(
                        step['icon'] as IconData,
                        size: 16,
                        color: isCurrent ? Colors.white : (isPassed ? AppColors.primary : AppColors.getTextSecondaryColor(context)),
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
                        fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                        color: isCurrent ? AppColors.primary : AppColors.getTextSecondaryColor(context),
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

  Widget _buildPhotoCard() {
    final hasPhoto = _photos.isNotEmpty && _photos.first.startsWith('http');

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
                image: NetworkImage(_photos.first),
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
                    child: const Icon(Icons.delete_sweep_outlined, size: 48, color: AppColors.primary),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Catégorie: ${_category.toUpperCase()}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Aucune image jointe par le citoyen',
                    style: TextStyle(fontSize: 12, color: AppColors.getTextSecondaryColor(context)),
                  ),
                ],
              ),
            )
          : null,
    );
  }

  Widget _buildInfoCard(String formattedDate) {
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
                  'Déchet ${_category.toUpperCase()}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              _buildPriorityBadge(_priority),
            ],
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: AppColors.getBorderColor(context)),
          const SizedBox(height: 16),
          _buildDetailRow(Icons.place_outlined, 'Localisation', [_address, if (_quartier.isNotEmpty) 'Quartier: $_quartier', if (_commune.isNotEmpty) 'Commune: $_commune'].join(' • ')),
          const SizedBox(height: 14),
          _buildDetailRow(Icons.scale_outlined, 'Volume estimé', _size),
          const SizedBox(height: 14),
          _buildDetailRow(Icons.access_time_outlined, 'Signalé le', formattedDate),
          const SizedBox(height: 14),
          _buildDetailRow(Icons.notes_outlined, 'Précisions citoyen',
              FrenchLabels.decode(_description)),
          if (_voiceNoteUrl != null && _voiceNoteUrl!.isNotEmpty) ...[
            const SizedBox(height: 16),
            VoiceNotePlayer(
              audioUrl: _voiceNoteUrl!,
              durationSeconds: _voiceNoteDuration,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCitizenCard() {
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
            child: const Icon(Icons.person_outline, color: AppColors.primary, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Citoyen émetteur', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 2),
                Text(
                  _citoyenName,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                ),
                if (_citoyenPhone != null && _citoyenPhone!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    _citoyenPhone!,
                    style: TextStyle(fontSize: 13, color: AppColors.getTextSecondaryColor(context)),
                  ),
                ],
              ],
            ),
          ),
          if (_citoyenPhone != null && _citoyenPhone!.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.copy, color: AppColors.primary, size: 20),
              tooltip: 'Copier le numéro',
              onPressed: () {
                Clipboard.setData(ClipboardData(text: _citoyenPhone!));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Numéro de téléphone copié !'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 12, color: AppColors.getTextSecondaryColor(context))),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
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

  Widget _buildActionSection(int currentStep) {
    if (_isUpdating) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    switch (currentStep) {
      case 0: // Reçu -> Accepté
        return ElevatedButton(
          onPressed: () => _updateStatus('acceptée', 'Signalement pris en charge avec succès !'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            elevation: 0,
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.assignment_turned_in, size: 20),
              SizedBox(width: 10),
              Flexible(
                child: Text(
                  'Prendre en charge ce signalement',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        );

      case 1: // Accepté -> En route
        return ElevatedButton(
          onPressed: () => _updateStatus('en_route', 'Équipe déclarée en déplacement sur site !'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF9C27B0), // Purple for En route
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            elevation: 0,
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.local_shipping, size: 20),
              SizedBox(width: 10),
              Flexible(
                child: Text(
                  'Démarrer l\'intervention (En route)',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        );

      case 2: // En route -> Collecté
        return ElevatedButton(
          onPressed: () => _updateStatus('collectée', 'Collecte validée ! Le citoyen et la mairie sont informés.'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            elevation: 0,
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle_outline, size: 20),
              SizedBox(width: 10),
              Flexible(
                child: Text(
                  'Valider la collecte terminée',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        );

      case 3: // Collecté
      default:
        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFE8F5E9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF4CAF50).withValues(alpha: 0.3)),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.verified, color: Color(0xFF2E7D32), size: 24),
              SizedBox(width: 10),
              Text(
                'Collecte clôturée avec succès',
                style: TextStyle(color: Color(0xFF2E7D32), fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ],
          ),
        );
    }
  }
}
