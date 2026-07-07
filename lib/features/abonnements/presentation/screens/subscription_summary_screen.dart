import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/subscription_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../citoyen/presentation/providers/citoyen_providers.dart';
import '../../data/repositories/supabase_abonnement_repository.dart';
import '../../domain/services/payment_service.dart';
import '../providers/abonnement_providers.dart';

class SubscriptionSummaryScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> pme;

  const SubscriptionSummaryScreen({super.key, required this.pme});

  @override
  ConsumerState<SubscriptionSummaryScreen> createState() => _SubscriptionSummaryScreenState();
}

class _SubscriptionSummaryScreenState extends ConsumerState<SubscriptionSummaryScreen> {
  bool _isProcessing = false;

  Map<String, dynamic> get _info {
    final infoList = widget.pme['pme_info'];
    if (infoList is List && infoList.isNotEmpty) {
      return Map<String, dynamic>.from(infoList.first as Map);
    }
    if (infoList is Map) return Map<String, dynamic>.from(infoList);
    return {};
  }

  String get _coverageZone {
    final zones = _info['zones'];
    if (zones is Map) return zones['name'] ?? zones['commune'] ?? widget.pme['location_commune'] ?? '-';
    if (zones is List && zones.isNotEmpty) {
      final z = zones.first as Map;
      return z['name'] ?? z['commune'] ?? widget.pme['location_commune'] ?? '-';
    }
    return widget.pme['location_commune'] ?? '-';
  }

  Future<void> _payAndSubscribe() async {
    setState(() => _isProcessing = true);

    try {
      final active = await ref.read(abonnementRepositoryProvider).getActiveAbonnement();
      if (active != null) {
        if (mounted) _showError(SubscriptionConstants.alreadySubscribedMessage);
        return;
      }

      final paymentService = ref.read(paymentServiceProvider);
      await paymentService.paySubscription(
        pmeId: widget.pme['id'] as String,
        amount: SubscriptionConstants.monthlyAmountGnf,
      );

      ref.invalidate(activeAbonnementProvider);
      ref.invalidate(recentSubscriptionsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Abonnement activé avec succès !'),
            backgroundColor: Colors.green.shade600,
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.go('/dashboard-citoyen');
      }
    } on AlreadySubscribedException {
      if (mounted) _showError(SubscriptionConstants.alreadySubscribedMessage);
    } on PaymentFailedException catch (e) {
      if (mounted) _showError(e.message);
    } catch (e) {
      if (mounted) _showError('Erreur de paiement : $e');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text('Récapitulatif', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.getBackgroundColor(context),
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle('Informations PME'),
            const SizedBox(height: 12),
            _buildInfoCard([
              _InfoRow('Nom de la PME', widget.pme['name'] ?? '-'),
              _InfoRow('Adresse', widget.pme['location_address'] ?? '-'),
              _InfoRow('Zone de couverture', _coverageZone),
              _InfoRow('Contact', widget.pme['phone'] ?? '-'),
            ]),
            const SizedBox(height: 28),
            _buildSectionTitle('Abonnement'),
            const SizedBox(height: 12),
            _buildInfoCard([
              _InfoRow(
                'Montant',
                '${SubscriptionConstants.monthlyAmountGnf.toStringAsFixed(0)} ${SubscriptionConstants.currency} / mois',
                highlight: true,
              ),
            ]),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, color: AppColors.primary, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      SubscriptionConstants.subscriptionDisclaimer,
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _isProcessing ? null : _payAndSubscribe,
                child: _isProcessing
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text(
                        'Payer et s\'abonner',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
    );
  }

  Widget _buildInfoCard(List<Widget> rows) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.getSurfaceColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.getBorderColor(context)),
      ),
      child: Column(children: rows),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _InfoRow(this.label, this.value, {this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: TextStyle(
                fontSize: highlight ? 16 : 14,
                fontWeight: highlight ? FontWeight.bold : FontWeight.w600,
                color: highlight ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
