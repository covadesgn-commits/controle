import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/guinea_geography.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/usine_providers.dart';

class UsineCommandeDetailScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> order;

  const UsineCommandeDetailScreen({
    super.key,
    required this.order,
  });

  @override
  ConsumerState<UsineCommandeDetailScreen> createState() => _UsineCommandeDetailScreenState();
}

class _UsineCommandeDetailScreenState extends ConsumerState<UsineCommandeDetailScreen> {
  late String _currentStatus;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _currentStatus = (widget.order['orderStatus'] ?? widget.order['status'] ?? 'confirmed').toString();
  }

  Future<void> _updateStatus(String newStatus) async {
    final orderId = (widget.order['_id'] ?? widget.order['id'] ?? '').toString();
    if (orderId.isEmpty) return;

    setState(() => _isUpdating = true);
    try {
      await ref.read(usineRepositoryProvider).updateOrderStatus(orderId, newStatus);
      setState(() {
        _currentStatus = newStatus;
        widget.order['orderStatus'] = newStatus;
        widget.order['status'] = newStatus;
      });
      ref.invalidate(factoryOrdersProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newStatus == 'delivered'
                  ? 'Commande marquée comme livrée !'
                  : 'Commande marquée en cours de préparation !',
            ),
            backgroundColor: AppColors.primary,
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
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat('#,###', 'fr_FR');
    final order = widget.order;

    final orderId = (order['_id'] ?? order['id'] ?? '').toString();
    final shortId = orderId.length > 8 ? orderId.substring(orderId.length - 8) : orderId;

    final buyer = order['buyer'] as Map<String, dynamic>?;
    final shippingAddress = order['shippingAddress'] as Map<String, dynamic>?;

    final clientName = buyer?['name'] ?? order['users']?['name'] ?? 'Client CoVaDeS';
    final clientPhone = buyer?['phone'] ?? shippingAddress?['phone'] ?? 'Non renseigné';
    final street = shippingAddress?['address'] ?? 'Adresse principale';
    final commune = shippingAddress?['commune'] ??
        buyer?['location']?['commune'] ??
        GuineaGeography.defaultCommune;
    final city = shippingAddress?['city'] ??
        buyer?['location']?['city'] ??
        GuineaGeography.cityForCommuneOrDefault(commune);

    final paymentMethod = order['paymentMethod'] ?? 'orange_money';
    final paymentRef = order['paymentReference'] ?? '';
    final totalAmount = (order['totalAmount'] as num?)?.toInt() ?? 0;

    final rawDate = order['createdAt'] ?? order['createdat'];
    final dateFormatted = rawDate != null
        ? DateTime.tryParse(rawDate.toString())?.toString().split('.')[0] ?? ''
        : '';

    final items = (order['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    // Statuts backend : confirmed / processing / shipped / delivered / cancelled
    final lowerStatus = _currentStatus.toLowerCase();
    final isDelivered =
        lowerStatus == 'delivered' || lowerStatus.contains('livr');
    final isProcessing =
        lowerStatus == 'processing' || lowerStatus.contains('cours');
    final isCancelled =
        lowerStatus == 'cancelled' || lowerStatus.contains('annul');
    final isClosed = isDelivered || isCancelled;

    final String statusLabel;
    switch (lowerStatus) {
      case 'delivered':
        statusLabel = 'Livrée';
      case 'shipped':
        statusLabel = 'En livraison';
      case 'processing':
        statusLabel = 'En préparation';
      case 'cancelled':
        statusLabel = 'Annulée';
      default:
        statusLabel = lowerStatus.contains('livr')
            ? 'Livrée'
            : (lowerStatus.contains('cours') ? 'En préparation' : 'Confirmée');
    }

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      appBar: AppBar(
        title: Text(
          'Détail Commande #$shortId',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.getSurfaceColor(context),
        foregroundColor: AppColors.getTextPrimaryColor(context),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status & Reference Header
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.getSurfaceColor(context),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.getBorderColor(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.receipt_long_rounded, color: AppColors.primary, size: 22),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          statusLabel,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Référence : #$orderId',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  if (dateFormatted.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Passée le : $dateFormatted',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Buyer Information
            const Text(
              'Informations de Livraison & Contact',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.getSurfaceColor(context),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.getBorderColor(context)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.person_outline, color: AppColors.primary, size: 20),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              clientName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Téléphone : $clientPhone',
                              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.location_on_outlined, color: AppColors.primary, size: 20),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$commune, $city',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              street,
                              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Items List
            Text(
              'Articles Commandés (${items.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.getSurfaceColor(context),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.getBorderColor(context)),
              ),
              child: items.isEmpty
                  ? const Text('Aucun détail d\'article.')
                  : ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const Divider(height: 20),
                      itemBuilder: (context, idx) {
                        final it = items[idx];
                        final itName = it['name'] ?? 'Article Marketplace';
                        final itPrice = (it['price'] as num?)?.toInt() ?? 0;
                        final itQty = (it['quantity'] as num?)?.toInt() ?? 1;
                        final itSub = (it['subtotal'] as num?)?.toInt() ?? (itPrice * itQty);
                        final itImg = it['image'] as String?;

                        return Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                width: 44,
                                height: 44,
                                color: AppColors.primary.withValues(alpha: 0.08),
                                child: (itImg != null && itImg.startsWith('http'))
                                    ? Image.network(itImg, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.inventory_2_outlined, color: AppColors.primary, size: 20))
                                    : const Icon(Icons.inventory_2_outlined, color: AppColors.primary, size: 20),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    itName,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$itQty x ${currencyFormat.format(itPrice)} GNF',
                                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${currencyFormat.format(itSub)} GNF',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
                            ),
                          ],
                        );
                      },
                    ),
            ),

            const SizedBox(height: 20),

            // Financial Summary & Payment
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.getSurfaceColor(context),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.getBorderColor(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Mode de règlement :', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                      Text(
                        paymentMethod == 'orange_money' ? 'Orange Money Guinée' : 'À la livraison',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 13),
                      ),
                    ],
                  ),
                  if (paymentRef.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Réf. Paiement :', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                        Text(paymentRef, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ],
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'TOTAL REÇU',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      Text(
                        '${currencyFormat.format(totalAmount)} GNF',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // Operational Action Buttons
            if (!isClosed) ...[
              if (!isProcessing) ...[
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: _isUpdating ? null : () => _updateStatus('processing'),
                    icon: const Icon(Icons.inventory_outlined, color: AppColors.primary),
                    label: const Text(
                      'Marquer en cours de préparation',
                      style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isUpdating ? null : () => _updateStatus('delivered'),
                  icon: const Icon(Icons.check_circle_outline, color: Colors.white),
                  label: _isUpdating
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text(
                          'Valider et Marquer comme livrée',
                          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 15),
                        ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ] else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 24),
                    const SizedBox(width: 10),
                    Text(
                      isDelivered
                          ? 'Commande entièrement livrée au client'
                          : 'Commande annulée',
                      style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
