import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/guinea_geography.dart';
import '../../../../core/providers/location_provider.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/services/token_storage_service.dart';
import '../../../../core/utils/error_handler.dart';
import '../../data/repositories/citoyen_repository.dart';
import '../../../../core/theme/app_colors.dart';
import '../widgets/voice_note_recorder.dart';

class ReportWasteScreen extends ConsumerStatefulWidget {
  const ReportWasteScreen({super.key});

  @override
  ConsumerState<ReportWasteScreen> createState() => _ReportWasteScreenState();
}

class _ReportWasteScreenState extends ConsumerState<ReportWasteScreen> {
  final _formKey = GlobalKey<FormState>();
  String _category = 'plastique';
  String _size = 'moyen';
  String _priority = 'moyenne';

  final _descController = TextEditingController();
  final _addressController = TextEditingController();

  File? _selectedImage;
  File? _recordedAudio;
  int _audioDuration = 0;
  bool _isLoading = false;
  bool _isLoadingLocation = false;
  /// Photo obligatoire : erreur persistante sous la carte photo (blocage V2
  /// n°12 — la SnackBar seule ne suffisait pas, l'échec paraissait silencieux).
  bool _photoError = false;
  /// Dernière erreur GPS affichée en dur sous le bouton (blocage V2 n°13).
  String? _locationError;
  final bool _useAI = false;
  double _lat = 0.0;
  double _lng = 0.0;
  String? _detectedCommune;
  String? _detectedQuartier;

  /// Commune et coordonnées du profil (repli quand le GPS n'est pas activé).
  String? _profileCommune;
  double? _profileLat;
  double? _profileLng;

  final ImagePicker _picker = ImagePicker();

  final List<String> _categories = ['plastique', 'verre', 'papier', 'organique', 'electronique'];
  final List<String> _sizes = ['petit', 'moyen', 'grand', 'très_grand'];
  final List<String> _priorities = ['faible', 'moyenne', 'haute', 'urgente'];

  String _formatCategory(String cat) {
    switch (cat) {
      case 'plastique':
        return 'Plastique';
      case 'verre':
        return 'Verre';
      case 'papier':
        return 'Papier / Carton';
      case 'organique':
        return 'Organique';
      case 'electronique':
        return 'Électronique';
      default:
        return cat;
    }
  }

  IconData _getCategoryIcon(String cat) {
    switch (cat) {
      case 'plastique':
        return Icons.local_drink_outlined;
      case 'verre':
        return Icons.wine_bar_outlined;
      case 'papier':
        return Icons.article_outlined;
      case 'organique':
        return Icons.eco_outlined;
      case 'electronique':
        return Icons.devices_other_outlined;
      default:
        return Icons.delete_outline;
    }
  }

  String _formatSize(String sz) {
    switch (sz) {
      case 'petit':
        return 'Petit (Sac)';
      case 'moyen':
        return 'Moyen (Poubelle)';
      case 'grand':
        return 'Grand (Conteneur)';
      case 'très_grand':
        return 'Très Grand';
      default:
        return sz;
    }
  }

  String _formatPriority(String pr) {
    switch (pr) {
      case 'faible':
        return 'Faible';
      case 'moyenne':
        return 'Moyenne';
      case 'haute':
        return 'Haute';
      case 'urgente':
        return 'Urgente';
      default:
        return pr;
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(source: source, imageQuality: 70);
      if (image == null) return;
      if (!mounted) return;

      setState(() {
        _selectedImage = File(image.path);
        _photoError = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erreur d'accès à la caméra: $e")));
      }
    }
  }

  Future<void> _getCurrentPosition() async {
    setState(() {
      _isLoadingLocation = true;
      _locationError = null;
    });
    try {
      final locationService = ref.read(locationServiceProvider);
      final location = await locationService.getCurrentLocation();

      setState(() {
        _lat = location.latitude;
        _lng = location.longitude;
        _detectedCommune = location.commune;
        _detectedQuartier = location.quartier;

        _addressController.text = location.administrativeAddress ??
            "${location.latitude.toStringAsFixed(4)}, ${location.longitude.toStringAsFixed(4)} (${location.commune})";
      });

      if (mounted && location.commune.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.my_location, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text('Position détectée : ${location.commune}${(location.quartier != null && location.quartier!.isNotEmpty) ? " • ${location.quartier}" : ""}')),
              ],
            ),
            backgroundColor: AppColors.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      // LocationException porte déjà un message clair en français (dont le
      // timeout ~10 s du LocationService) : l'afficher tel quel, en dur.
      final message = e is LocationException
          ? e.message
          : 'Erreur GPS: $e';
      if (mounted) {
        setState(() => _locationError = message);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingLocation = false);
    }
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) {
      // L'erreur de champ peut être hors écran : le signaler aussi par SnackBar.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez compléter les champs en rouge avant d\'envoyer le signalement.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (_selectedImage == null) {
      setState(() => _photoError = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ajoutez une photo du dépôt pour envoyer le signalement.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final repo = ref.read(citoyenRepositoryProvider);

      final finalCommune = _detectedCommune ??
          _profileCommune ??
          GuineaGeography.defaultCommune;
      // Coordonnées : GPS si valides et en Guinée, sinon celles du profil,
      // sinon le centre de la zone pilote — jamais [0, 0].
      var finalLat = _lat;
      var finalLng = _lng;
      if (!GuineaGeography.isInGuinea(finalLat, finalLng)) {
        if (_profileLat != null &&
            _profileLng != null &&
            GuineaGeography.isInGuinea(_profileLat!, _profileLng!)) {
          finalLat = _profileLat!;
          finalLng = _profileLng!;
        } else {
          finalLat = GuineaGeography.pilotLatitude;
          finalLng = GuineaGeography.pilotLongitude;
        }
      }

      await repo.reportWaste(
        category: _category,
        size: _size,
        priority: _priority,
        description: _descController.text,
        address: _addressController.text.isEmpty ? "Position détectée" : _addressController.text,
        commune: finalCommune,
        quartier: _detectedQuartier,
        lat: finalLat,
        lng: finalLng,
        imageFile: _selectedImage!,
        audioFile: _recordedAudio,
        audioDurationSeconds: _audioDuration,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('Signalement envoyé à la Mairie et aux PME de $finalCommune !'),
                ),
              ],
            ),
            backgroundColor: AppColors.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ErrorHandler.getErrorMessage(e)),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _checkLostData();
    _loadProfileLocation();
  }

  /// Charge la commune et les coordonnées enregistrées dans le profil, pour
  /// ne jamais envoyer un signalement avec la commune par défaut « Ratoma »
  /// et des coordonnées [0, 0] quand l'usager n'active pas le GPS.
  Future<void> _loadProfileLocation() async {
    final userData = await TokenStorageService.getUserData();
    final loc = userData?['location'];
    if (loc is Map) {
      final coords = loc['coordinates'];
      double? lat;
      double? lng;
      if (coords is List && coords.length >= 2) {
        lng = (coords[0] as num?)?.toDouble();
        lat = (coords[1] as num?)?.toDouble();
      }
      if (mounted) {
        setState(() {
          _profileCommune = loc['commune']?.toString();
          _profileLat = lat;
          _profileLng = lng;
        });
      }
    }
  }

  Future<void> _checkLostData() async {
    final LostDataResponse response = await _picker.retrieveLostData();
    if (response.isEmpty) return;
    if (response.file != null && mounted) {
      setState(() {
        _selectedImage = File(response.file!.path);
      });
    }
  }

  @override
  void dispose() {
    _descController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text('Signaler un déchet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
        backgroundColor: AppColors.getBackgroundColor(context),
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // AI Intelligence Badge / Card
              Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.auto_awesome, color: AppColors.primary, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Remplissage intelligent',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                          ),
                          Text(
                            'Analyse automatique par IA (Bientôt disponible)',
                            style: TextStyle(fontSize: 12, color: AppColors.getTextSecondaryColor(context)),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _useAI,
                      activeThumbColor: AppColors.primary,
                      onChanged: null,
                    ),
                  ],
                ),
              ),

              // Photo Upload Card
              _buildSectionCard(
                title: 'Photo du déchet *',
                subtitle: 'Prenez une photo claire pour aider les équipes de collecte',
                icon: Icons.camera_alt_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      backgroundColor: AppColors.getSurfaceColor(context),
                      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
                      builder: (BuildContext ctx) {
                        return SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Wrap(
                              children: [
                                ListTile(
                                  leading: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(Icons.camera_alt, color: AppColors.primary),
                                  ),
                                  title: const Text('Prendre une photo', style: TextStyle(fontWeight: FontWeight.w600)),
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    _pickImage(ImageSource.camera);
                                  },
                                ),
                                ListTile(
                                  leading: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(Icons.photo_library, color: AppColors.primary),
                                  ),
                                  title: const Text('Choisir dans la galerie', style: TextStyle(fontWeight: FontWeight.w600)),
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    _pickImage(ImageSource.gallery);
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                  child: Container(
                    height: 190,
                    decoration: BoxDecoration(
                      color: AppColors.getSurfaceColor(context),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _photoError
                            ? AppColors.error
                            : _selectedImage != null
                                ? AppColors.primary
                                : AppColors.getBorderColor(context),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      image: _selectedImage != null
                          ? DecorationImage(image: FileImage(_selectedImage!), fit: BoxFit.cover)
                          : null,
                    ),
                    child: Stack(
                      children: [
                        if (_selectedImage == null)
                          Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.add_a_photo_outlined, size: 36, color: AppColors.primary),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Ajouter une photo',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.primary),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Format JPG, PNG (Max 10Mo)',
                                  style: TextStyle(fontSize: 12, color: AppColors.getTextSecondaryColor(context)),
                                ),
                              ],
                            ),
                          ),
                        if (_selectedImage != null)
                          Align(
                            alignment: Alignment.topRight,
                            child: Padding(
                              padding: const EdgeInsets.all(10.0),
                              child: Material(
                                color: Colors.black.withValues(alpha: 0.6),
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () => setState(() => _selectedImage = null),
                                  child: const Padding(
                                    padding: EdgeInsets.all(8.0),
                                    child: Icon(Icons.close, color: Colors.white, size: 18),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                    if (_photoError) ...[
                      const SizedBox(height: 8),
                      const Row(
                        children: [
                          Icon(Icons.error_outline, color: AppColors.error, size: 16),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Ajoutez une photo du dépôt pour envoyer le signalement.',
                              style: TextStyle(color: AppColors.error, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Category Selection Card
              _buildSectionCard(
                title: 'Catégorie de déchet',
                subtitle: 'Sélectionnez le type principal',
                icon: Icons.category_outlined,
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _categories.map((cat) {
                    final isSelected = _category == cat;
                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => setState(() => _category = cat),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.primary : AppColors.getSurfaceColor(context),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected ? AppColors.primary : AppColors.getBorderColor(context),
                            width: 1.5,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(alpha: 0.25),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                              : null,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _getCategoryIcon(cat),
                              size: 16,
                              color: isSelected ? Colors.white : AppColors.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _formatCategory(cat),
                              style: TextStyle(
                                color: isSelected ? Colors.white : AppColors.getTextPrimaryColor(context),
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 16),

              // Size & Urgency Card
              _buildSectionCard(
                title: 'Taille & Priorité',
                subtitle: 'Volume estimé et niveau d\'urgence',
                icon: Icons.speed_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Volume estimé', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _sizes.map((sz) {
                        final isSelected = _size == sz;
                        return ChoiceChip(
                          label: Text(_formatSize(sz)),
                          selected: isSelected,
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : AppColors.getTextPrimaryColor(context),
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            fontSize: 12,
                          ),
                          backgroundColor: AppColors.getSurfaceColor(context),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: isSelected ? AppColors.primary : AppColors.getBorderColor(context),
                            ),
                          ),
                          onSelected: (selected) {
                            if (selected) setState(() => _size = sz);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    const Text('Niveau d\'urgence', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _priorities.map((pr) {
                        final isSelected = _priority == pr;
                        final isUrgent = pr == 'urgente';
                        return ChoiceChip(
                          label: Text(_formatPriority(pr)),
                          selected: isSelected,
                          selectedColor: isUrgent ? Colors.red.shade600 : AppColors.primary,
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : AppColors.getTextPrimaryColor(context),
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            fontSize: 12,
                          ),
                          backgroundColor: AppColors.getSurfaceColor(context),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: isSelected
                                  ? (isUrgent ? Colors.red.shade600 : AppColors.primary)
                                  : AppColors.getBorderColor(context),
                            ),
                          ),
                          onSelected: (selected) {
                            if (selected) setState(() => _priority = pr);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Localisation Card with 1-click automatic GPS detection
              _buildSectionCard(
                title: 'Localisation du déchet',
                subtitle: 'Activez votre position pour détecter automatiquement votre commune',
                icon: Icons.location_on_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // One-click GPS activation button
                    InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: _isLoadingLocation ? null : _getCurrentPosition,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: _isLoadingLocation
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Icon(Icons.my_location, color: Colors.white, size: 18),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _detectedCommune != null ? 'Localité détectée : $_detectedCommune' : 'Activer ma position',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary),
                                  ),
                                  Text(
                                    _detectedCommune != null
                                        ? 'Commune confirmée automatiquement'
                                        : 'Toucher pour détecter automatiquement la commune',
                                    style: TextStyle(fontSize: 12, color: AppColors.getTextSecondaryColor(context)),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.gps_fixed, color: AppColors.primary, size: 20),
                          ],
                        ),
                      ),
                    ),
                    if (_locationError != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.error_outline, color: AppColors.error, size: 16),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _locationError!,
                              style: const TextStyle(color: AppColors.error, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 14),

                    // Address / Landmark input
                    TextFormField(
                      controller: _addressController,
                      decoration: InputDecoration(
                        labelText: 'Adresse ou repère',
                        hintText: 'Ex: Carrefour Nongo, en face de la pharmacie',
                        filled: true,
                        fillColor: AppColors.getSurfaceColor(context),
                        prefixIcon: const Icon(Icons.pin_drop_outlined, color: AppColors.primary),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: AppColors.getBorderColor(context)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: AppColors.getBorderColor(context)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: AppColors.primary, width: 2),
                        ),
                      ),
                      validator: (val) => val == null || val.trim().isEmpty ? 'Veuillez activer votre position ou entrer un repère' : null,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Description Card & Message Vocal
              _buildSectionCard(
                title: 'Description & Message Vocal',
                subtitle: 'Détails textuels ou note vocale pour guider la PME',
                icon: Icons.notes_outlined,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _descController,
                      decoration: InputDecoration(
                        hintText: 'Ex: Présence d\'eaux stagnantes, accessibilité pour camion...',
                        filled: true,
                        fillColor: AppColors.getSurfaceColor(context),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: AppColors.getBorderColor(context)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: AppColors.getBorderColor(context)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: AppColors.primary, width: 2),
                        ),
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 14),
                    VoiceNoteRecorder(
                      initialAudioFile: _recordedAudio,
                      onAudioChanged: (file, duration) {
                        setState(() {
                          _recordedAudio = file;
                          _audioDuration = duration;
                        });
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // Modern Action Button
              _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : ElevatedButton(
                      onPressed: _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        elevation: 0,
                        shadowColor: Colors.transparent,
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.send_rounded, size: 20),
                          SizedBox(width: 10),
                          Text(
                            'Envoyer le signalement',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.getSurfaceColor(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.getBorderColor(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppColors.primary, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.getTextSecondaryColor(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}
