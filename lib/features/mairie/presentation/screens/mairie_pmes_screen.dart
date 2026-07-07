import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/supabase_mairie_repository.dart';
import '../providers/mairie_providers.dart';

/// Écran mairie : validation des PME de la commune.
class MairiePmesScreen extends ConsumerWidget {
  const MairiePmesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pmesAsync = ref.watch(mairiePmesProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFFBFBFB),
      appBar: AppBar(
        title: const Text('PME de la commune', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: pmesAsync.when(
        data: (pmes) {
          if (pmes.isEmpty) {
            return const Center(
              child: Text(
                'Aucune PME inscrite dans votre commune.',
                style: TextStyle(color: AppColors.textSecondary),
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
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Erreur: $err')),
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
          if (_info?['representative_name'] != null) ...[
            const SizedBox(height: 4),
            Text('Responsable : ${_info!['representative_name']}', style: const TextStyle(fontSize: 13)),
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
        ],
      ),
    );
  }
}
