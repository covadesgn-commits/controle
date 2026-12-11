import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/usine_providers.dart';
import '../widgets/custom_button.dart';

class UsineMatiereDetailScreen extends ConsumerStatefulWidget {
  final String id;
  final String type;
  final String quantity;
  final String provenance;
  final String date;
  final double pricePerUnit;
  final String initialStatus;

  const UsineMatiereDetailScreen({
    super.key,
    required this.id,
    required this.type,
    required this.quantity,
    required this.provenance,
    required this.date,
    this.pricePerUnit = 0.0,
    this.initialStatus = 'disponible',
  });

  @override
  ConsumerState<UsineMatiereDetailScreen> createState() => _UsineMatiereDetailScreenState();
}

class _UsineMatiereDetailScreenState extends ConsumerState<UsineMatiereDetailScreen> {
  late String _currentStatus;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.initialStatus;
  }

  Future<void> _handleReserve() async {
    setState(() => _isLoading = true);
    final messenger = ScaffoldMessenger.of(context);

    try {
      final repository = ref.read(usineRepositoryProvider);
      final qtyNum = double.tryParse(widget.quantity.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 1.0;
      final totalAmount = widget.pricePerUnit * qtyNum;

      await repository.buyMaterial(
        materialId: widget.id,
        factoryId: '', // Taken from auth token in backend
        amount: totalAmount,
      );

      ref.invalidate(availableMaterialsProvider);
      ref.invalidate(usineStatsProvider);

      if (mounted) {
        setState(() {
          _currentStatus = 'réservé';
          _isLoading = false;
        });
        messenger.showSnackBar(
          SnackBar(
            content: Text('${widget.type} réservé avec succès ! Demande transmise au ZTT.'),
            backgroundColor: AppColors.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        messenger.showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _handleRecover() async {
    setState(() => _isLoading = true);
    final messenger = ScaffoldMessenger.of(context);

    try {
      final repository = ref.read(usineRepositoryProvider);
      await repository.markMaterialRecovered(widget.id);

      ref.invalidate(availableMaterialsProvider);
      ref.invalidate(usineStatsProvider);

      if (mounted) {
        setState(() {
          _currentStatus = 'récupéré';
          _isLoading = false;
        });
        messenger.showSnackBar(
          SnackBar(
            content: Text('Récupération de ${widget.type} validée avec succès !'),
            backgroundColor: const Color(0xFF2E7D32),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        messenger.showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat('#,###', 'fr_FR');
    final qtyNum = double.tryParse(widget.quantity.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 1.0;
    final totalEstimate = widget.pricePerUnit * qtyNum;

    Color statusColor;
    String statusLabel;
    switch (_currentStatus) {
      case 'réservé':
        statusColor = const Color(0xFFEF6C00);
        statusLabel = 'Réservé';
        break;
      case 'récupéré':
        statusColor = const Color(0xFF2E7D32);
        statusLabel = 'Récupéré & Valorisé';
        break;
      default:
        statusColor = AppColors.primary;
        statusLabel = 'Disponible pour enlèvement';
    }

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text(
          'Détails de la matière',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: AppColors.getSurfaceColor(context),
        foregroundColor: AppColors.getTextPrimaryColor(context),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              color: AppColors.getSurfaceColor(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          widget.type.toUpperCase(),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Quantité : ${widget.quantity}',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.getTextPrimaryColor(context),
                    ),
                  ),
                  if (widget.pricePerUnit > 0) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Prix unitaire : ${currencyFormat.format(widget.pricePerUnit)} GNF / unité • Total estimé : ${currencyFormat.format(totalEstimate)} GNF',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.getTextSecondaryColor(context),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    label: 'Centre ZTT source',
                    value: widget.provenance,
                  ),
                  if (widget.date.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _InfoRow(
                      icon: Icons.calendar_today_outlined,
                      label: 'Date de tri',
                      value: widget.date,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Actions opérationnelles',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.getTextPrimaryColor(context),
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (_isLoading)
                    const Center(child: CircularProgressIndicator())
                  else if (_currentStatus == 'disponible') ...[
                    CustomButton(
                      onPressed: _handleReserve,
                      text: 'Réserver cette matière (Transmettre au ZTT)',
                      isOutline: true,
                    ),
                  ] else if (_currentStatus == 'réservé') ...[
                    CustomButton(
                      onPressed: _handleRecover,
                      text: 'Confirmer la récupération physique à l\'usine',
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFA5D6A7)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.verified, color: Color(0xFF2E7D32), size: 24),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Cette matière a été récupérée avec succès et intégrée au cycle de valorisation de votre usine.',
                              style: TextStyle(color: Color(0xFF1B5E20), fontSize: 13, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),
                  Text(
                    'Description & Traçabilité CoVaDeS',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.getTextPrimaryColor(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Cette matière provient de signalements citoyens collectés par les PME agréées et triés dans une Zone de Transit et de Traitement (ZTT). '
                    'Toute réservation est automatiquement notifiée aux agents du centre de transit pour préparer l\'enlèvement.',
                    style: TextStyle(
                      color: AppColors.getTextSecondaryColor(context),
                      height: 1.5,
                      fontSize: 13,
                    ),
                  ),
                ],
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
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: AppColors.getTextSecondaryColor(context),
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.getTextPrimaryColor(context),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
