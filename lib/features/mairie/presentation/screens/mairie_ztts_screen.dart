import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/error_handler.dart';
import '../../data/repositories/supabase_mairie_repository.dart';
import '../providers/mairie_providers.dart';

/// Écran mairie : validation et suivi des centres de tri ZTT de la commune.
class MairieZttsScreen extends ConsumerStatefulWidget {
  const MairieZttsScreen({super.key});

  @override
  ConsumerState<MairieZttsScreen> createState() => _MairieZttsScreenState();
}

class _MairieZttsScreenState extends ConsumerState<MairieZttsScreen> {
  Map<String, dynamic> _extractInfo(Map<String, dynamic> z) {
    final raw = z['zttInfo'] ?? z['ztt_info'];
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return {};
  }

  bool _isZttActive(Map<String, dynamic> z) {
    return z['isActive'] == true || z['isactive'] == true;
  }

  String _getValidationStatus(Map<String, dynamic> z) {
    final info = _extractInfo(z);
    final status = (info['validationStatus'] ?? info['validation_status'] ?? '').toString();
    if (status.isNotEmpty) return status;
    return _isZttActive(z) ? 'approved' : 'pending';
  }

  @override
  Widget build(BuildContext context) {
    final zttsAsync = ref.watch(mairieZttsProvider);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: const Color(0xFFFBFBFB),
        appBar: AppBar(
          title: const Text('Centres ZTT de la commune', style: TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: Colors.white,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          bottom: const TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            tabs: [
              Tab(text: 'En attente'),
              Tab(text: 'Validés'),
              Tab(text: 'Rejetés'),
            ],
          ),
        ),
        body: zttsAsync.when(
          data: (ztts) {
            final pending = ztts.where((z) => _getValidationStatus(z) == 'pending').toList();
            final approved = ztts.where((z) => _getValidationStatus(z) == 'approved').toList();
            final rejected = ztts.where((z) => _getValidationStatus(z) == 'rejected').toList();

            return TabBarView(
              children: [
                _buildList(pending, 'Aucun centre ZTT en attente de validation.'),
                _buildList(approved, 'Aucun centre ZTT validé pour le moment.'),
                _buildList(rejected, 'Aucun centre ZTT refusé.'),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
          error: (err, _) => Center(child: Text(ErrorHandler.getErrorMessage(err))),
        ),
      ),
    );
  }

  Widget _buildList(List<Map<String, dynamic>> ztts, String emptyMessage) {
    if (ztts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.recycling_outlined, size: 48, color: AppColors.textSecondary),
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
      onRefresh: () async => ref.invalidate(mairieZttsProvider),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: ztts.length,
        itemBuilder: (context, index) {
          final z = ztts[index];
          return _ZttCard(
            ztt: z,
            info: _extractInfo(z),
            status: _getValidationStatus(z),
          );
        },
      ),
    );
  }
}

class _ZttCard extends ConsumerStatefulWidget {
  final Map<String, dynamic> ztt;
  final Map<String, dynamic> info;
  final String status;

  const _ZttCard({
    required this.ztt,
    required this.info,
    required this.status,
  });

  @override
  ConsumerState<_ZttCard> createState() => _ZttCardState();
}

class _ZttCardState extends ConsumerState<_ZttCard> {
  bool _loading = false;

  Future<void> _confirmAction(BuildContext context, {required bool approved, required String name}) async {
    final title = approved ? 'Valider le centre ZTT' : 'Rejeter le centre ZTT';
    final content = approved
      ? 'Voulez-vous valider le centre de tri "$name" ? Il pourra trier et expédier les matières vers les usines.'
      : 'Voulez-vous rejeter l\'inscription du centre de tri "$name" ?';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: approved ? AppColors.primary : AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(approved ? 'Valider' : 'Rejeter'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _loading = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final zttId = (widget.ztt['_id'] ?? widget.ztt['id']).toString();
      await ref.read(mairieRepositoryProvider).validateZtt(zttId, approved: approved);
      ref.invalidate(mairieZttsProvider);
      ref.invalidate(mairieGlobalStatsProvider);
      messenger.showSnackBar(
        SnackBar(
          content: Text(approved ? 'Centre ZTT validé avec succès !' : 'Centre ZTT rejeté.'),
          backgroundColor: approved ? AppColors.success : AppColors.error,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(ErrorHandler.getErrorMessage(e)),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final centerName = widget.info['centerName'] ?? widget.ztt['name'] ?? 'Centre de Tri ZTT';
    final phone = widget.ztt['phone']?.toString() ?? '';
    final address = widget.info['address'] ?? widget.ztt['location']?['address'] ?? 'Commune locale';
    final dateStr = widget.ztt['createdAt']?.toString() ?? '';

    Color badgeColor = Colors.orange;
    String badgeText = 'En attente';
    if (widget.status == 'approved') {
      badgeColor = AppColors.primary;
      badgeText = 'Validé';
    } else if (widget.status == 'rejected') {
      badgeColor = Colors.red;
      badgeText = 'Rejeté';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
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
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                child: const Icon(Icons.recycling_rounded, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      centerName.toString(),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      address.toString(),
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(color: badgeColor, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          if (phone.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.phone_outlined, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Text('Téléphone : $phone', style: const TextStyle(fontSize: 13, color: AppColors.textPrimary)),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: phone));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Numéro copié !'), duration: Duration(seconds: 1)),
                    );
                  },
                  child: const Icon(Icons.copy_rounded, size: 14, color: AppColors.primary),
                ),
              ],
            ),
          ],
          if (dateStr.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Inscrit le : ${dateStr.split("T").first}',
              style: const TextStyle(fontSize: 12, color: AppColors.textHint),
            ),
          ],
          if (widget.status == 'pending') ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _loading ? null : () => _confirmAction(context, approved: false, name: centerName.toString()),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Rejeter'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _loading ? null : () => _confirmAction(context, approved: true, name: centerName.toString()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _loading
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Valider le centre', style: TextStyle(fontWeight: FontWeight.bold)),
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
