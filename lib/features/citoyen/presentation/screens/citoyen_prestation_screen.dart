import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/custom_text_field.dart';
import '../../../abonnements/presentation/providers/abonnement_providers.dart';

class CitoyenPrestationScreen extends ConsumerStatefulWidget {
  const CitoyenPrestationScreen({super.key});

  @override
  ConsumerState<CitoyenPrestationScreen> createState() => _CitoyenPrestationScreenState();
}

class _CitoyenPrestationScreenState extends ConsumerState<CitoyenPrestationScreen> {
  final _peopleController = TextEditingController();
  final _locationController = TextEditingController();

  String? _selectedEvent;
  String? _selectedConsumption;
  bool _isSearching = false;

  final List<String> _events = [
    'Mariage',
    'Baptême',
    'Conférence',
    'Fête',
    'Remise de diplôme',
    'Autres',
  ];

  final List<Map<String, dynamic>> _consumptions = [
    {'title': 'Jus / Boissons en sachets', 'icon': Icons.local_drink_outlined},
    {'title': 'Eau en sachets', 'icon': Icons.water_drop_outlined},
    {'title': 'Nourriture emballée (plastique)', 'icon': Icons.inventory_2_outlined},
    {'title': 'Boissons en verre', 'icon': Icons.wine_bar_outlined},
    {'title': 'Mixte', 'icon': Icons.restaurant_outlined},
  ];

  @override
  void dispose() {
    _peopleController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _searchPmes() async {
    if (_selectedEvent == null ||
        _selectedConsumption == null ||
        _peopleController.text.isEmpty ||
        _locationController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez remplir tous les champs obligatoires')),
      );
      return;
    }

    final commune = LocationService.extractCommuneFromText(_locationController.text);
    if (commune == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Précisez une commune de Conakry dans le lieu (Kaloum, Dixinn, Matam, Ratoma ou Matoto).',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isSearching = true);

    try {
      final repository = ref.read(abonnementRepositoryProvider);
      final pmes = await repository.getAvailablePMEs(
        commune: commune,
        administrativeAddress: _locationController.text.trim(),
      );

      if (!mounted) return;

      if (pmes.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Aucune PME disponible à $commune pour votre événement.')),
        );
        return;
      }

      _showPmeResults(commune, pmes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur de recherche : $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  void _showPmeResults(String commune, List<Map<String, dynamic>> pmes) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (_, scrollController) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.getBorderColor(context),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'PME disponibles à $commune',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                'Événement : $_selectedEvent • ${_peopleController.text} personnes',
                style: TextStyle(fontSize: 13, color: AppColors.getTextSecondaryColor(context)),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: pmes.length,
                  itemBuilder: (_, index) {
                    final pme = pmes[index];

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                          child: const Icon(Icons.business, color: AppColors.primary),
                        ),
                        title: Text(
                          pme['name'] ?? 'PME',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          pme['location_address'] ?? pme['location_commune'] ?? commune,
                        ),
                        trailing: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            context.push('/subscription/summary', extra: pme);
                          },
                          child: const Text('Choisir', style: TextStyle(color: Colors.white, fontSize: 12)),
                        ),
                        isThreeLine: true,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text('Prestation de service', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.getBackgroundColor(context),
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Organisez un événement et trouvez une PME pour gérer vos déchets',
              style: TextStyle(fontSize: 16, color: AppColors.textSecondary, height: 1.5),
            ),
            const SizedBox(height: 32),
            _buildSectionTitle("Type d'événement *"),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: _events.map((event) {
                final isSelected = _selectedEvent == event;
                return GestureDetector(
                  onTap: () => setState(() => _selectedEvent = event),
                  child: Container(
                    width: (MediaQuery.of(context).size.width - 48 - 12) / 2,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: AppColors.getSurfaceColor(context),
                      border: Border.all(
                        color: isSelected ? AppColors.primary : AppColors.getBorderColor(context),
                        width: isSelected ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      event,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isSelected ? AppColors.primary : AppColors.textPrimary,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 32),
            _buildSectionTitle('Type de consommation * (déchets majoritaires)'),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: _consumptions.map((consumption) {
                final isSelected = _selectedConsumption == consumption['title'];
                return GestureDetector(
                  onTap: () => setState(() => _selectedConsumption = consumption['title']),
                  child: Container(
                    width: (MediaQuery.of(context).size.width - 48 - 12) / 2,
                    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
                    decoration: BoxDecoration(
                      color: AppColors.getSurfaceColor(context),
                      border: Border.all(
                        color: isSelected ? AppColors.primary : AppColors.getBorderColor(context),
                        width: isSelected ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary.withValues(alpha: 0.1)
                                : AppColors.getBackgroundColor(context),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            consumption['icon'],
                            color: isSelected ? AppColors.primary : AppColors.textSecondary,
                            size: 28,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          consumption['title'],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: isSelected ? AppColors.primary : AppColors.textPrimary,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 32),
            _buildSectionTitle('Nombre approximatif de personnes *'),
            CustomTextField(
              controller: _peopleController,
              hintText: 'Ex: 150',
              prefixIcon: Icons.people_outline,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 24),
            _buildSectionTitle("Lieu de l'événement *"),
            CustomTextField(
              controller: _locationController,
              hintText: 'Ex: Kipé, Ratoma — Conakry',
              prefixIcon: Icons.location_on_outlined,
            ),
            const SizedBox(height: 48),
            PrimaryButton(
              text: 'Rechercher des PME',
              isLoading: _isSearching,
              onPressed: _searchPmes,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
