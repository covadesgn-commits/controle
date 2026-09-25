import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/error_handler.dart';
import '../../data/repositories/supabase_mairie_repository.dart';
import '../providers/mairie_providers.dart';

/// Écran mairie : validation des PME de la commune.
class MairiePmesScreen extends ConsumerStatefulWidget {
  const MairiePmesScreen({super.key});

  @override
  ConsumerState<MairiePmesScreen> createState() => _MairiePmesScreenState();
}

class _MairiePmesScreenState extends ConsumerState<MairiePmesScreen> {
  Map<String, dynamic> _extractInfo(Map<String, dynamic> p) {
    final raw = p['pmeInfo'] ?? p['pme_info'];
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is List && raw.isNotEmpty && raw.first is Map) {
      return Map<String, dynamic>.from(raw.first as Map);
    }
    return {};
  }

  bool _isPmeActive(Map<String, dynamic> p) {
    return p['isActive'] == true || p['isactive'] == true;
  }

  String _getValidationStatus(Map<String, dynamic> p) {
    final info = _extractInfo(p);
    final status = (info['validationStatus'] ?? info['validation_status'] ?? '').toString();
    if (status.isNotEmpty) return status;
    return _isPmeActive(p) ? 'approved' : 'pending';
  }

  @override
  Widget build(BuildContext context) {
    final pmesAsync = ref.watch(mairiePmesProvider);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: const Color(0xFFFBFBFB),
        appBar: AppBar(
          title: const Text('PME de la commune', style: TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: Colors.white,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          bottom: const TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            tabs: [
              Tab(text: 'En attente'),
              Tab(text: 'Validées'),
              Tab(text: 'Rejetées'),
            ],
          ),
        ),
        body: pmesAsync.when(
          data: (pmes) {
            final pending = pmes.where((p) => _getValidationStatus(p) == 'pending').toList();
            final approved = pmes.where((p) => _getValidationStatus(p) == 'approved').toList();
            final rejected = pmes.where((p) => _getValidationStatus(p) == 'rejected').toList();

            return TabBarView(
              children: [
                _buildList(pending, 'Aucune PME en attente de validation.'),
                _buildList(approved, 'Aucune PME validée pour le moment.'),
                _buildList(rejected, 'Aucune PME refusée.'),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
          error: (err, _) => Center(child: Text(ErrorHandler.getErrorMessage(err))),
        ),
      ),
    );
  }

  Widget _buildList(List<Map<String, dynamic>> pmes, String emptyMessage) {
    if (pmes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.business_outlined, size: 48, color: AppColors.textSecondary),
              const SizedBox(height: 12),
              Text(
                emptyMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 15),
              ),
            ],
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(mairiePmesProvider),
      child: ListView.separated(
        padding: const EdgeInsets.all(24),
        itemCount: pmes.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final pme = pmes[index];
          return _PmeValidationCard(pme: pme);
        },
      ),
    );
  }
}

class _PmeValidationCard extends ConsumerStatefulWidget {
  final Map<String, dynamic> pme;

  const _PmeValidationCard({required this.pme});

  @override
  ConsumerState<_PmeValidationCard> createState() => _PmeValidationCardState();
}

class _PmeValidationCardState extends ConsumerState<_PmeValidationCard> {
  bool _loading = false;

  Map<String, dynamic>? get _info {
    final raw = widget.pme['pmeInfo'] ?? widget.pme['pme_info'];
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is List && raw.isNotEmpty && raw.first is Map) {
      return Map<String, dynamic>.from(raw.first as Map);
    }
    return null;
  }

  String get _pmeId => (widget.pme['_id'] ?? widget.pme['id'] ?? '').toString();

  String get _status {
    final validation = (_info?['validationStatus'] ?? _info?['validation_status'] ?? '').toString();
    if (validation == 'pending') return 'En attente';
    if (validation == 'rejected') return 'Refusée';
    if (validation == 'approved') return 'Validée';
    final isActive = widget.pme['isActive'] == true || widget.pme['isactive'] == true;
    return isActive ? 'Validée' : 'En attente';
  }

  Color get _statusColor {
    if (_status == 'Validée') return AppColors.success;
    if (_status == 'En attente') return Colors.orange;
    return AppColors.error;
  }

  Future<void> _validate(bool approved) async {
    if (_pmeId.isEmpty) return;
    setState(() => _loading = true);
    try {
      final repo = ref.read(mairieRepositoryProvider);
      await repo.validatePme(_pmeId, approved: approved);
      ref.invalidate(mairiePmesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(approved ? 'PME validée avec succès !' : 'PME refusée'),
            backgroundColor: approved ? AppColors.success : AppColors.error,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ErrorHandler.getErrorMessage(e)), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _confirmAction(BuildContext context, {required bool approved, required String name}) async {
    final title = approved ? 'Accepter la PME ?' : 'Rejeter la demande ?';
    final content = approved
        ? 'Voulez-vous valider l\'agrément de la PME "$name" ? Elle aura accès à son tableau de bord et sera visible pour les citoyens de la commune.'
        : 'Voulez-vous rejeter l\'inscription de la PME "$name" ? Son accès sera bloqué.';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: approved ? AppColors.primary : AppColors.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              approved ? 'Confirmer l\'agrément' : 'Confirmer le rejet',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _validate(approved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final businessName = _info?['businessName'] ?? _info?['businessname'] ?? widget.pme['name'] ?? 'PME';
    final contactName = widget.pme['name'] ?? 'Non renseigné';
    final address = widget.pme['location']?['address'] ?? widget.pme['location_address'] ?? 'Adresse non renseignée';
    final phone = (widget.pme['phone'] ?? '').toString();
    final ifu = (_info?['ifu'] ?? '').toString();
    final rccm = (_info?['rccm'] ?? '').toString();
    final rawDate = widget.pme['createdAt'] ?? widget.pme['created_at'];

    String formattedDate = '';
    if (rawDate != null) {
      try {
        final dt = DateTime.parse(rawDate.toString());
        formattedDate = '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
      } catch (_) {}
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  businessName.toString(),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(_status, style: TextStyle(color: _statusColor, fontWeight: FontWeight.w700, fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.person_outline, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Responsable : $contactName',
                  style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Localisation : $address',
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          if (phone.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.phone_outlined, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Text('Contact : $phone', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: phone));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Numéro copié !'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(4),
                  child: const Padding(
                    padding: EdgeInsets.all(2.0),
                    child: Icon(Icons.copy_rounded, size: 14, color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ],
          if (ifu.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Numéro IFU : $ifu', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ],
          if (rccm.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Numéro RCCM : $rccm', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ],
          if (formattedDate.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Date de demande : $formattedDate', style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
          ],
          if (_info?['zone'] != null) ...[
            const SizedBox(height: 6),
            Text('Zone assignée : ${_info!['zone']?['name'] ?? _info!['zone']}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary)),
          ],
          if (_status == 'En attente' || _status == 'Inactive') ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _loading ? null : () => _confirmAction(context, approved: false, name: businessName.toString()),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                    ),
                    child: const Text('Rejeter'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                    onPressed: _loading ? null : () => _confirmAction(context, approved: true, name: businessName.toString()),
                    child: _loading
                        ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Accepter', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
          if (_status == 'Validée') ...[
             const SizedBox(height: 16),
             SizedBox(
               width: double.infinity,
               child: OutlinedButton.icon(
                 icon: const Icon(Icons.map_outlined, size: 18),
                 label: const Text('Modifier Zone'),
                 onPressed: _loading ? null : _showZoneDialog,
               ),
             ),
          ]
        ],
      ),
    );
  }

  Future<void> _showZoneDialog() async {
    setState(() => _loading = true);
    try {
      final repo = ref.read(mairieRepositoryProvider);
      final zones = await repo.getZones();
      
      if (!mounted) return;
      setState(() => _loading = false);

      if (zones.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Aucune zone disponible.')),
        );
        return;
      }

      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('Sélectionner une zone'),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: zones.length,
                itemBuilder: (context, index) {
                  final zone = zones[index];
                  final pmeIdVal = _pmeId;
                  final isAssigned = zone['assignedPME'] != null && zone['assignedPME'] != pmeIdVal;
                  return ListTile(
                    title: Text(zone['name'] ?? 'Zone sans nom'),
                    subtitle: isAssigned ? const Text('Déjà assignée', style: TextStyle(color: Colors.red)) : null,
                    enabled: !isAssigned,
                    onTap: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      Navigator.pop(context);
                      setState(() => _loading = true);
                      try {
                        await repo.assignZone(pmeIdVal, (zone['_id'] ?? zone['id']).toString());
                        ref.invalidate(mairiePmesProvider);
                        if (mounted) {
                          messenger.showSnackBar(
                            const SnackBar(content: Text('Zone assignée avec succès !'), backgroundColor: AppColors.success),
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          messenger.showSnackBar(
                            SnackBar(content: Text(ErrorHandler.getErrorMessage(e)), backgroundColor: AppColors.error),
                          );
                        }
                      } finally {
                        if (mounted) setState(() => _loading = false);
                      }
                    },
                  );
                },
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
            ],
          );
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ErrorHandler.getErrorMessage(e))),
        );
      }
    }
  }
}
