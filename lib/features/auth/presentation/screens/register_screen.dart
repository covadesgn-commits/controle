import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/custom_text_field.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/error_handler.dart';
import '../../../../core/constants/guinea_geography.dart';
import '../../../../core/providers/notifications_provider.dart';
import '../../../citoyen/presentation/providers/citoyen_providers.dart';
import '../providers/auth_providers.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  final String role;
  
  const RegisterScreen({super.key, required this.role});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _nomController = TextEditingController();
  final _contactController = TextEditingController();
  final _quartierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String _selectedCity = GuineaGeography.defaultCity;
  String _selectedCommune = GuineaGeography.defaultCommune;
  
  bool _isLoading = false;
  bool _isLocating = false;
  /// Erreur serveur affichée en dur sous le bouton (reste visible : une
  /// inscription qui échoue ne doit jamais paraître « sans effet », V2 flux 1).
  String? _errorMessage;

  void _clearError() {
    if (_errorMessage != null) setState(() => _errorMessage = null);
  }
  
  double? _latitude;
  double? _longitude;

  Future<void> _detectLocation() async {
    setState(() => _isLocating = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Veuillez activer les services de géolocalisation sur votre téléphone.'),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Permission de localisation refusée.'),
                backgroundColor: AppColors.error,
              ),
            );
          }
          return;
        }
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () => throw TimeoutException(
          'Impossible de récupérer votre position. Vérifiez le GPS ou choisissez Labé Centre.',
        ),
      );

      _latitude = position.latitude;
      _longitude = position.longitude;

      try {
        final placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          final locality = (p.locality ?? p.subAdministrativeArea ?? '').toLowerCase();
          
          // Chercher une correspondance dans les communes de Guinée
          for (final city in GuineaGeography.cities) {
            final communes = GuineaGeography.getCommunesForCity(city);
            for (final com in communes) {
              if (locality.contains(com.toLowerCase()) || com.toLowerCase().contains(locality)) {
                _selectedCity = city;
                _selectedCommune = com;
                break;
              }
            }
          }
          if (p.street != null && p.street!.isNotEmpty) {
            _quartierController.text = p.street!;
          } else if (p.subLocality != null && p.subLocality!.isNotEmpty) {
            _quartierController.text = p.subLocality!;
          }
        }
      } catch (_) {}

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('📍 Localisation détectée : $_selectedCommune ($_selectedCity)'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final message = e is TimeoutException
            ? 'Impossible de récupérer votre position. Vérifiez le GPS ou choisissez Labé Centre.'
            : 'Erreur de détection GPS: ${e.toString()}';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez remplir tous les champs obligatoires.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    
    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Les mots de passe ne correspondent pas.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final authRepository = ref.read(authRepositoryProvider);
      
      final phoneClean = _contactController.text.trim();
      final emailGenerated = '$phoneClean@covades.gn';
      final quartier = _quartierController.text.trim();
      final fullAddress = quartier.isNotEmpty
          ? '$quartier, $_selectedCommune, $_selectedCity'
          : '$_selectedCommune, $_selectedCity';

      final Map<String, dynamic> metadata = {
        'role': widget.role,
        'name': _nomController.text.trim(),
        'full_name': _nomController.text.trim(),
        'business_name': _nomController.text.trim(),
        'center_name': _nomController.text.trim(),
        'factory_name': _nomController.text.trim(),
        'phone': phoneClean,
        'contact_phone': phoneClean,
        'location_city': _selectedCity,
        'city': _selectedCity,
        'location_commune': _selectedCommune,
        'commune': _selectedCommune,
        'location_quartier': quartier,
        'quartier': quartier,
        'location_address': fullAddress,
        'address': fullAddress,
        if (_latitude != null && _longitude != null) 'location_coordinates_lat': _latitude,
        if (_latitude != null && _longitude != null) 'location_coordinates_lng': _longitude,
      };

      final result = await authRepository.signUp(
        email: emailGenerated,
        password: _passwordController.text.trim(),
        metadata: metadata,
      );

      if (mounted) {
        _clearFields();

        if (result.pendingValidation || widget.role == 'pme' || widget.role == 'ztt') {
          final isZtt = widget.role == 'ztt';
          await showDialog(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: Colors.green),
                  SizedBox(width: 8),
                  Text('Demande transmise !', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
              content: Text(
                isZtt
                    ? 'Votre dossier d\'inscription ZTT a été transmis avec succès à la Mairie de $_selectedCommune.\n\nVotre compte reste en attente de validation par les services municipaux. Vous pourrez vous connecter dès validation de votre centre de tri.'
                    : 'Votre dossier d\'inscription PME a été transmis avec succès à la Mairie de $_selectedCommune.\n\nVotre compte reste en attente de validation par les services municipaux. Vous pourrez vous connecter dès validation de votre agrément.',
                style: const TextStyle(fontSize: 14, height: 1.4),
              ),
              actions: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                  onPressed: () {
                    Navigator.pop(ctx);
                    context.go('/login');
                  },
                  child: const Text('Compris', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          );
        } else {
          // Compte actif : entrée directe dans l'app, sans code SMS.
          ref.invalidate(userNotificationsProvider);
          ref.invalidate(userProfileProvider);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Inscription réussie. Bienvenue sur CoVaDeS !'),
              backgroundColor: AppColors.primary,
              behavior: SnackBarBehavior.floating,
            ),
          );
          context.go('/');
        }
      }
    } catch (e) {
      if (mounted) {
        final errorMsg = ErrorHandler.getErrorMessage(e);
        setState(() => _errorMessage = errorMsg);
        if (errorMsg.contains('mairie enregistrée')) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Row(
                children: [
                  Icon(Icons.account_balance_outlined, color: Colors.orange),
                  SizedBox(width: 8),
                  Text('Mairie introuvable', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
              content: Text(
                errorMsg,
                style: const TextStyle(fontSize: 14, height: 1.4),
              ),
              actions: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('D\'accord', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMsg),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _clearFields() {
    _nomController.clear();
    _contactController.clear();
    _quartierController.clear();
    _passwordController.clear();
    _confirmPasswordController.clear();
  }

  @override
  void dispose() {
    _nomController.dispose();
    _contactController.dispose();
    _quartierController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String roleTitle;
    String nameHint;

    switch(widget.role) {
      case 'pme':
        roleTitle = 'PME / Entreprise';
        nameHint = 'Nom de l\'entreprise (Raison sociale)';
        break;
      case 'citizen':
        roleTitle = 'Citoyen';
        nameHint = 'Nom complet';
        break;
      case 'ztt':
        roleTitle = 'Zone de Transit';
        nameHint = 'Nom du centre ZTT';
        break;
      case 'usine':
        roleTitle = 'Usine';
        nameHint = 'Nom de l\'usine / Entreprise';
        break;
      case 'mairie':
        roleTitle = 'Mairie';
        nameHint = 'Nom de la mairie';
        break;
      default:
        roleTitle = 'Utilisateur';
        nameHint = 'Nom complet';
    }

    final availableCommunes = GuineaGeography.getCommunesForCity(_selectedCity);
    if (!availableCommunes.contains(_selectedCommune) && availableCommunes.isNotEmpty) {
      _selectedCommune = availableCommunes.first;
    }

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      appBar: AppBar(
        title: Text('Inscription $roleTitle', style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.getBackgroundColor(context),
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(
                      child: Icon(
                        Icons.person_add_outlined,
                        color: AppColors.primary,
                        size: 52,
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // 1. Nom complet / Organisation
                    CustomTextField(
                      controller: _nomController,
                      hintText: nameHint,
                      prefixIcon: widget.role == 'pme' || widget.role == 'usine' ? Icons.business_outlined : Icons.person_outline,
                      onChanged: (_) => _clearError(),
                      validator: (val) => val == null || val.trim().isEmpty ? 'Veuillez saisir votre nom' : null,
                    ),
                    const SizedBox(height: 16),

                    // 2. Contact / Téléphone
                    CustomTextField(
                      controller: _contactController,
                      hintText: 'Numéro de téléphone (ex: 622112233)',
                      prefixIcon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      onChanged: (_) => _clearError(),
                      validator: (val) => val == null || val.trim().isEmpty ? 'Veuillez saisir votre numéro de téléphone' : null,
                    ),
                    const SizedBox(height: 16),

                    // 3. Localisation : Liste déroulante des Villes de Guinée
                    DropdownButtonFormField<String>(
                      value: _selectedCity,
                      decoration: InputDecoration(
                        labelText: 'Ville de Guinée *',
                        prefixIcon: const Icon(Icons.location_city_outlined, color: AppColors.primary),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: AppColors.getSurfaceColor(context),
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
                    const SizedBox(height: 16),

                    // 4. Localisation : Liste déroulante des Communes correspondantes
                    DropdownButtonFormField<String>(
                      value: _selectedCommune.isNotEmpty && availableCommunes.contains(_selectedCommune)
                          ? _selectedCommune
                          : (availableCommunes.isNotEmpty ? availableCommunes.first : null),
                      decoration: InputDecoration(
                        labelText: 'Commune correspondante *',
                        prefixIcon: const Icon(Icons.map_outlined, color: AppColors.primary),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: AppColors.getSurfaceColor(context),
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
                    const SizedBox(height: 16),

                    // 5. Quartier / Adresse spécifique
                    CustomTextField(
                      controller: _quartierController,
                      hintText: 'Quartier / Adresse spécifique (ex: Boulbinet, Kipé)',
                      prefixIcon: Icons.home_outlined,
                    ),
                    const SizedBox(height: 8),

                    // Bouton GPS automatique d'aide facultative
                    OutlinedButton.icon(
                      onPressed: _isLocating ? null : _detectLocation,
                      icon: _isLocating 
                          ? const SizedBox(
                              width: 16, 
                              height: 16, 
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)
                            )
                          : const Icon(Icons.my_location, size: 18, color: AppColors.primary),
                      label: Text(
                        _isLocating ? 'Détection GPS en cours...' : '📍 Pré-remplir via ma position GPS actuelle',
                        style: const TextStyle(fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w600),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 6. Mot de passe
                    CustomTextField(
                      controller: _passwordController,
                      hintText: 'Mot de passe',
                      prefixIcon: Icons.lock_outline,
                      obscureText: true,
                      onChanged: (_) => _clearError(),
                      validator: (val) {
                        if (val == null || val.isEmpty) return 'Veuillez créer un mot de passe';
                        if (val.length < 6) return 'Le mot de passe doit faire au moins 6 caractères';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // 7. Confirmer le mot de passe
                    CustomTextField(
                      controller: _confirmPasswordController,
                      hintText: 'Confirmer le mot de passe',
                      prefixIcon: Icons.lock_outline,
                      obscureText: true,
                      onChanged: (_) => _clearError(),
                      validator: (val) {
                        if (val == null || val.isEmpty) return 'Veuillez confirmer votre mot de passe';
                        if (val != _passwordController.text) return 'Les mots de passe ne correspondent pas';
                        return null;
                      },
                    ),
                    const SizedBox(height: 28),

                    // Bouton Valider l'inscription
                    PrimaryButton(
                      text: "S'inscrire",
                      isLoading: _isLoading,
                      onPressed: _register,
                    ),
                    // Erreur serveur persistante (V2 flux 1) : reste
                    // affichée tant que l'utilisateur ne retente pas.
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.error.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: AppColors.error,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  color: AppColors.error,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Déjà un compte ? '),
                        TextButton(
                          onPressed: () {
                            final redirect = GoRouterState.of(context).uri.queryParameters['redirect'];
                            if (redirect != null && redirect.isNotEmpty) {
                              context.go('/login?redirect=${Uri.encodeComponent(redirect)}');
                            } else {
                              context.go('/login');
                            }
                          },
                          child: const Text(
                            'Se connecter',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (_isLoading)
              Container(
                color: Colors.black.withValues(alpha: 0.5),
                child: const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
