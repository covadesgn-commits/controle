import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/models/ztt_delivery.dart';
import '../providers/ztt_providers.dart';

/// Réception des lots livrés par les PME (V2 blocage 7, flux 38 KO).
/// Liste les signalements au statut `livrée_ztt` (GET /api/ztt/deliveries)
/// et permet de les peser / réceptionner (POST /api/ztt/entries).
class ZttReceptionScreen extends ConsumerWidget {
  const ZttReceptionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deliveriesAsync = ref.watch(zttPendingDeliveriesProvider);

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text(
          'Lots à réceptionner',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.getBackgroundColor(context),
        foregroundColor: AppColors.getTextPrimaryColor(context),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(zttPendingDeliveriesProvider),
            tooltip: 'Rafraîchir',
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async => ref.invalidate(zttPendingDeliveriesProvider),
        child: deliveriesAsync.when(
          data: (deliveries) {
            if (deliveries.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 120),
                  Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Center(
                    child: Text(
                      'Aucun lot en attente de réception.',
                      style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
                    ),
                  ),
                  SizedBox(height: 8),
                  Center(
                    child: Text(
                      'Les lots livrés par les PME apparaîtront ici pour être pesés.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: deliveries.length,
              itemBuilder: (context, index) {
                final delivery = deliveries[index];
                return _DeliveryCard(delivery: delivery);
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
          error: (error, stack) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Impossible de charger les lots à réceptionner. Vérifiez votre connexion puis réessayez.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DeliveryCard extends ConsumerWidget {
  final ZttDelivery delivery;

  const _DeliveryCard({required this.delivery});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dateLabel = delivery.deliveredDate != null
        ? DateFormat('EEEE d MMMM y à HH:mm', 'fr_FR').format(delivery.deliveredDate!)
        : 'Date inconnue';
    final place = [
      if (delivery.address.isNotEmpty) delivery.address,
      if (delivery.commune.isNotEmpty) delivery.commune,
    ].join(', ');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.getSurfaceColor(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.scale_outlined, color: AppColors.primary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        delivery.category,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'À peser',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.getTextSecondaryColor(context),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'En attente',
                    style: TextStyle(color: Colors.orange, fontWeight: FontWeight.w600, fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (delivery.pmeName.isNotEmpty)
              _InfoRow(icon: Icons.local_shipping_outlined, text: 'Livré par ${delivery.pmeName}'),
            if (place.isNotEmpty) _InfoRow(icon: Icons.location_on_outlined, text: place),
            _InfoRow(icon: Icons.calendar_today_outlined, text: dateLabel),
            if (delivery.citizenName.isNotEmpty)
              _InfoRow(icon: Icons.person_outline, text: 'Signalé par ${delivery.citizenName}'),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) => _ReceiveDialog(delivery: delivery),
                ),
                icon: const Icon(Icons.scale_outlined, size: 20, color: Colors.white),
                label: const Text(
                  'Peser et réceptionner',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiveDialog extends ConsumerStatefulWidget {
  final ZttDelivery delivery;

  const _ReceiveDialog({required this.delivery});

  @override
  ConsumerState<_ReceiveDialog> createState() => _ReceiveDialogState();
}

class _ReceiveDialogState extends ConsumerState<_ReceiveDialog> {
  final _weightController = TextEditingController();
  final _notesController = TextEditingController();
  String? _weightError;
  bool _isLoading = false;

  @override
  void dispose() {
    _weightController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final raw = _weightController.text.trim().replaceAll(',', '.');
    final weight = double.tryParse(raw);
    if (weight == null || weight <= 0) {
      setState(() => _weightError = 'Saisissez le poids pesé en kg (nombre supérieur à 0).');
      return;
    }
    setState(() {
      _weightError = null;
      _isLoading = true;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(zttRepositoryProvider).receiveDelivery(
            reportId: widget.delivery.id,
            receivedWeight: weight,
            notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
          );
      ref.invalidate(zttPendingDeliveriesProvider);
      ref.invalidate(zttHistoryProvider);
      if (mounted) {
        Navigator.pop(context);
        messenger.showSnackBar(
          SnackBar(
            content: Text('Lot réceptionné : $weight kg. Vous pouvez maintenant le trier.'),
            backgroundColor: AppColors.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        final message = e.toString().replaceFirst('Exception: ', '');
        messenger.showSnackBar(
          SnackBar(content: Text(message), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Réceptionner — ${widget.delivery.category}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pesez le lot reçu puis saisissez le poids réel. Le lot apparaîtra ensuite dans vos tris.',
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _weightController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Poids reçu (kg) *',
                hintText: 'Ex. 92',
                errorText: _weightError,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Notes (facultatif)',
                hintText: 'Ex. sacs déchirés, tri à prioriser…',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _submit,
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
          child: _isLoading
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Réceptionner', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
