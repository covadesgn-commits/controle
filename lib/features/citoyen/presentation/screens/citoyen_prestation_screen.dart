import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/guinea_geography.dart';
import '../../../../core/services/token_storage_service.dart';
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
  final _precisionAddressController = TextEditingController();

  String _selectedCity = GuineaGeography.defaultCity;
  String _selectedCommune = GuineaGeography.defaultCommune;

  String? _selectedEvent;
  String? _selectedConsumption;
  bool _isSearching = false;

  final List<String> _events = [
    'Mariage',
    'Baptême',
    'Conférence',
    'Fête / Concert',
    'Remise de diplôme',
    'Autres',
  ];

  final List<Map<String, dynamic>> _consumptions = [
    {'title': 'Jus / Boissons en sachets', 'icon': Icons.local_drink_outlined},
    {'title': 'Eau en sachets / bouteilles', 'icon': Icons.water_drop_outlined},
    {'title': 'Nourriture emballée (plastique)', 'icon': Icons.inventory_2_outlined},
    {'title': 'Boissons en verre', 'icon': Icons.wine_bar_outlined},
    {'title': 'Mixte / Tout déchet', 'icon': Icons.restaurant_outlined},
  ];

  @override
  void initState() {
    super.initState();
    _loadProfileLocation();
  }

  /// Pré-remplit ville/commune depuis le profil (Labé Centre pour le pilote)
  /// au lieu des défauts Conakry/Kaloum, qui menaient à « Aucune PME disponible ».
  Future<void> _loadProfileLocation() async {
    final userData = await TokenStorageService.getUserData();
    final loc = userData?['location'];
    if (loc is Map && mounted) {
      final commune = loc['commune']?.toString();
      final city = loc['city']?.toString() ??
          GuineaGeography.cityForCommune(commune);
      setState(() {
        if (commune != null && commune.isNotEmpty) {
          _selectedCommune = commune;
        }
        if (city != null && city.isNotEmpty) _selectedCity = city;
      });
    }
  }

  @override
  void dispose() {
    _peopleController.dispose();
    _precisionAddressController.dispose();
    super.dispose();
  }

  Future<void> _searchPmes() async {
    if (_selectedEvent == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Veuillez sélectionner le type d'événement.")),
      );
      return;
    }

    if (_selectedConsumption == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Veuillez sélectionner le type de déchets majoritaires.")),
      );
      return;
    }

    if (_peopleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez renseigner le nombre approximatif de personnes.')),
      );
      return;
    }

    setState(() => _isSearching = true);

    try {
      final repository = ref.read(abonnementRepositoryProvider);
      final pmes = await repository.getAvailablePMEs(
        commune: _selectedCommune,
        administrativeAddress: _precisionAddressController.text.trim(),
      );

      if (!mounted) return;

      if (pmes.isEmpty) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                const Icon(Icons.info_outline, color: AppColors.primary, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Aucune PME disponible',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.getTextPrimaryColor(context),
                    ),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Text(
                'Aucune PME inscrite et agréée n\'a été trouvée pour la commune de $_selectedCommune ($_selectedCity).\n\nVous pouvez choisir une autre commune voisine ou nous contacter.',
                style: const TextStyle(height: 1.4),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Fermer'),
              ),
            ],
          ),
        );
        return;
      }

      _showPmeResults(_selectedCity, _selectedCommune, pmes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur de recherche : $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  void _showPmeResults(String city, String commune, List<Map<String, dynamic>> pmes) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        builder: (_, scrollController) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.getBorderColor(context),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PME disponibles à $commune',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Événement : $_selectedEvent • ${_peopleController.text} personnes',
                          style: TextStyle(fontSize: 13, color: AppColors.getTextSecondaryColor(context)),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${pmes.length} PME',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: pmes.length,
                  itemBuilder: (_, index) {
                    final pme = pmes[index];
                    final pmeId = (pme['_id'] ?? pme['id'] ?? '').toString();
                    final pmeName = pme['name'] ?? 'PME de collecte';
                    final phone = (pme['phone'] ?? '').toString();
                    final locationMap = pme['location'] is Map ? pme['location'] as Map : {};
                    final address = locationMap['address'] ?? locationMap['commune'] ?? commune;
                    final pmeInfo = pme['pmeInfo'] is Map ? pme['pmeInfo'] as Map : {};
                    final businessName = pmeInfo['businessName'] ?? pmeName;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      elevation: 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: AppColors.getBorderColor(context)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                                  child: const Icon(Icons.business_outlined, color: AppColors.primary, size: 26),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        businessName,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textSecondary),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              address,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: AppColors.getTextSecondaryColor(context),
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.green.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.verified, size: 12, color: Colors.green),
                                      SizedBox(width: 4),
                                      Text('Agréée', style: TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            Row(
                              children: [
                                // Bouton Appeler
                                Expanded(
                                  child: OutlinedButton.icon(
                                    icon: const Icon(Icons.phone, size: 18, color: AppColors.primary),
                                    label: const Text('Appeler', style: TextStyle(color: AppColors.primary)),
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(color: AppColors.primary),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                    ),
                                    onPressed: () => _callPme(pmeName, phone),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                // Bouton Demander prestation
                                Expanded(
                                  child: ElevatedButton.icon(
                                    icon: const Icon(Icons.send_outlined, size: 18, color: Colors.white),
                                    label: const Text('Demander', style: TextStyle(color: Colors.white)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                    ),
                                    onPressed: () => _sendPrestationRequest(pmeId, pmeName, phone, ctx),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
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

  void _callPme(String pmeName, String phone) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.phone_in_talk, color: AppColors.primary, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                pmeName,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Numéro de contact enregistré dans MongoDB :'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    phone.isNotEmpty ? phone : 'Non renseigné',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1),
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy, size: 20, color: AppColors.primary),
                    tooltip: 'Copier le numéro',
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: phone));
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Numéro copié dans le presse-papier !')),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Future<void> _sendPrestationRequest(String pmeId, String pmeName, String pmePhone, BuildContext bottomSheetContext) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Confirmer la demande'),
        content: SingleChildScrollView(
          child: Text(
            'Voulez-vous envoyer une demande formelle de prestation à "$pmeName" pour votre événement "$_selectedEvent" à $_selectedCommune ?\n\nLa PME recevra immédiatement une notification avec vos coordonnées pour vous recontacter.',
            style: const TextStyle(height: 1.4),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Envoyer la demande', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final repo = ref.read(abonnementRepositoryProvider);
      await repo.sendPrestationRequest(
        pmeId: pmeId,
        eventType: _selectedEvent!,
        wasteType: _selectedConsumption!,
        peopleCount: _peopleController.text.trim(),
        city: _selectedCity,
        commune: _selectedCommune,
        notes: _precisionAddressController.text.trim(),
      );

      if (!mounted) return;
      if (bottomSheetContext.mounted) {
        Navigator.pop(bottomSheetContext);
      }

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Demande transmise !',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.getTextPrimaryColor(context),
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Text(
              'Votre demande de prestation a été enregistrée avec succès dans la base de données de CoVaDeS.\n\nLa PME $pmeName a été notifiée et prendra contact avec vous au numéro associé à votre profil.\n\nVous pouvez également la joindre directement au $pmePhone.',
              style: const TextStyle(height: 1.4),
            ),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Compris', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de l\'envoi : $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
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
    final availableCommunes = GuineaGeography.getCommunesForCity(_selectedCity);
    if (!availableCommunes.contains(_selectedCommune) && availableCommunes.isNotEmpty) {
      _selectedCommune = availableCommunes.first;
    }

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
              'Organisez un événement et mobilisez une PME agréée pour la collecte de vos déchets.',
              style: TextStyle(fontSize: 15, color: AppColors.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 28),

            // 1. LIEU DE L'ÉVÉNEMENT (Séparé selon exigences)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.getSurfaceColor(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.getBorderColor(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.place_outlined, color: AppColors.primary),
                      SizedBox(width: 8),
                      Text(
                        "Lieu de l'événement *",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Liste déroulante Ville
                  DropdownButtonFormField<String>(
                    value: _selectedCity,
                    decoration: InputDecoration(
                      labelText: 'Ville *',
                      prefixIcon: const Icon(Icons.location_city_outlined, color: AppColors.primary),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: AppColors.getBackgroundColor(context),
                    ),
                    items: GuineaGeography.cities.map((city) => DropdownMenuItem(
                      value: city,
                      child: Text(city),
                    )).toList(),
                    onChanged: (newCity) {
                      if (newCity != null) {
                        setState(() {
                          _selectedCity = newCity;
                          final communes = GuineaGeography.getCommunesForCity(newCity);
                          _selectedCommune = communes.isNotEmpty ? communes.first : '';
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 14),

                  // Liste déroulante Commune correspondante
                  DropdownButtonFormField<String>(
                    value: _selectedCommune.isNotEmpty && availableCommunes.contains(_selectedCommune)
                        ? _selectedCommune
                        : (availableCommunes.isNotEmpty ? availableCommunes.first : null),
                    decoration: InputDecoration(
                      labelText: 'Commune correspondante *',
                      prefixIcon: const Icon(Icons.map_outlined, color: AppColors.primary),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: AppColors.getBackgroundColor(context),
                    ),
                    items: availableCommunes.map((commune) => DropdownMenuItem(
                      value: commune,
                      child: Text(commune),
                    )).toList(),
                    onChanged: (newCommune) {
                      if (newCommune != null) {
                        setState(() => _selectedCommune = newCommune);
                      }
                    },
                  ),
                  const SizedBox(height: 14),

                  // Précision adresse / salle
                  CustomTextField(
                    controller: _precisionAddressController,
                    hintText: 'Précision du lieu (ex: Salle des Fêtes, Kipé Centre)',
                    prefixIcon: Icons.home_work_outlined,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // 2. TYPE D'ÉVÉNEMENT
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
            const SizedBox(height: 28),

            // 3. TYPE DE CONSOMMATION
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
                    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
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
                            size: 26,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          consumption['title'],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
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
            const SizedBox(height: 28),

            // 4. NOMBRE DE PERSONNES
            _buildSectionTitle('Nombre approximatif de personnes *'),
            CustomTextField(
              controller: _peopleController,
              hintText: 'Ex: 250 personnes',
              prefixIcon: Icons.people_outline,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 36),

            // Bouton Rechercher les PME
            PrimaryButton(
              text: 'Rechercher les PME disponibles',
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
