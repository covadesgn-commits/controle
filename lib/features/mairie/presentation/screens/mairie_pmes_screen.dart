import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/supabase_mairie_repository.dart';
import '../providers/mairie_providers.dart';

/// Écran mairie : validation des PME de la commune.
class MairiePmesScreen extends ConsumerStatefulWidget {
  const MairiePmesScreen({super.key});

  @override
  ConsumerState<MairiePmesScreen> createState() => _MairiePmesScreenState();
}

class _MairiePmesScreenState extends ConsumerState<MairiePmesScreen> {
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
            final pending = pmes.where((p) {
              final info = p['pme_info'] is Map ? p['pme_info'] as Map : (p['pme_info'] is List && p['pme_info'].isNotEmpty ? p['pme_info'].first : {});
              return info['validation_status'] == 'pending' || (info['validation_status'] == null && p['isactive'] == false);
            }).toList();
            
            final approved = pmes.where((p) {
              final info = p['pme_info'] is Map ? p['pme_info'] as Map : (p['pme_info'] is List && p['pme_info'].isNotEmpty ? p['pme_info'].first : {});
              return info['validation_status'] == 'approved' || p['isactive'] == true;
            }).toList();
            
            final rejected = pmes.where((p) {
              final info = p['pme_info'] is Map ? p['pme_info'] as Map : (p['pme_info'] is List && p['pme_info'].isNotEmpty ? p['pme_info'].first : {});
              return info['validation_status'] == 'rejected';
            }).toList();

            return TabBarView(
              children: [
                _buildList(pending, 'Aucune PME en attente.'),
                _buildList(approved, 'Aucune PME validée.'),
                _buildList(rejected, 'Aucune PME rejetée.'),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Erreur: $err')),
        ),
      ),
    );
  }

  Widget _buildList(List<Map<String, dynamic>> pmes, String emptyMessage) {
    if (pmes.isEmpty) {
      return Center(
        child: Text(
          emptyMessage,
          style: const TextStyle(color: AppColors.textSecondary),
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
    final raw = widget.pme['pme_info'];
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is List && raw.isNotEmpty && raw.first is Map) {
      return Map<String, dynamic>.from(raw.first as Map);
    }
    return null;
  }

  String get _status {
    final validation = _info?['validation_status'] as String?;
    if (validation == 'pending') return 'En attente';
    if (validation == 'rejected') return 'Refusée';
    return widget.pme['isactive'] == true ? 'Validée' : 'Inactive';
  }

  Color get _statusColor {
    if (_status == 'Validée') return AppColors.success;
    if (_status == 'En attente') return Colors.orange;
    return AppColors.error;
  }

  Future<void> _validate(bool approved) async {
    setState(() => _loading = true);
    try {
      final repo = ref.read(mairieRepositoryProvider);
      await repo.validatePme(widget.pme['id'] as String, approved: approved);
      ref.invalidate(mairiePmesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(approved ? 'PME validée avec succès' : 'PME refusée'),
            backgroundColor: approved ? AppColors.success : AppColors.error,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = _info?['businessname'] ?? widget.pme['name'] ?? 'PME';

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
                  name,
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
          const SizedBox(height: 8),
          Text(
            widget.pme['location_address']?.toString() ?? 'Adresse non renseignée',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          if (widget.pme['email'] != null && widget.pme['email'].toString().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Email : ${widget.pme['email']}', style: const TextStyle(fontSize: 13)),
          ],
          if (widget.pme['phone'] != null && widget.pme['phone'].toString().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Tél : ${widget.pme['phone']}', style: const TextStyle(fontSize: 13)),
          ],
          if (_info?['ifu'] != null && _info!['ifu'].toString().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('IFU : ${_info!['ifu']}', style: const TextStyle(fontSize: 13)),
          ],
          if (_info?['rccm'] != null && _info!['rccm'].toString().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('RCCM : ${_info!['rccm']}', style: const TextStyle(fontSize: 13)),
          ],
          if (_info?['zone'] != null) ...[
            const SizedBox(height: 4),
            Text('Zone assignée : ${_info!['zone']?['name'] ?? _info!['zone']}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary)),
          ],
          if (_status == 'En attente' || _status == 'Inactive') ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _loading ? null : () => _validate(false),
                    child: const Text('Refuser'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                    onPressed: _loading ? null : () => _validate(true),
                    child: _loading
                        ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Valider', style: TextStyle(color: Colors.white)),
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
                  final isAssigned = zone['assignedPME'] != null && zone['assignedPME'] != widget.pme['_id'] && zone['assignedPME'] != widget.pme['id'];
                  return ListTile(
                    title: Text(zone['name'] ?? 'Zone sans nom'),
                    subtitle: isAssigned ? const Text('Déjà assignée', style: TextStyle(color: Colors.red)) : null,
                    enabled: !isAssigned,
                    onTap: () async {
                      Navigator.pop(context);
                      setState(() => _loading = true);
                      try {
                        await repo.assignZone(widget.pme['id'] ?? widget.pme['_id'], zone['_id']);
                        ref.invalidate(mairiePmesProvider);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Zone assignée avec succès !'), backgroundColor: AppColors.success),
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                           ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error),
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
          SnackBar(content: Text('Erreur lors du chargement des zones: $e')),
        );
      }
    }
  }
}
