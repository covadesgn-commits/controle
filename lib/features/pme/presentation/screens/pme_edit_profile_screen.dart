import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/error_handler.dart';
import '../../../../shared/widgets/custom_text_field.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../providers/pme_providers.dart';

/// Écran « Modifier mes coordonnées » (PME) :
/// formulaire pré-rempli depuis le profil PME, sauvegarde via
/// PUT /api/pme/profile (coordonnées + infos entreprise).
class PmeEditProfileScreen extends ConsumerStatefulWidget {
  const PmeEditProfileScreen({super.key});

  @override
  ConsumerState<PmeEditProfileScreen> createState() =>
      _PmeEditProfileScreenState();
}

class _PmeEditProfileScreenState extends ConsumerState<PmeEditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _businessNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _quartierController = TextEditingController();
  final _communeController = TextEditingController();
  final _ifuController = TextEditingController();
  final _rccmController = TextEditingController();
  final _licenseController = TextEditingController();

  bool _isSaving = false;
  bool _initialised = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _businessNameController.dispose();
    _addressController.dispose();
    _quartierController.dispose();
    _communeController.dispose();
    _ifuController.dispose();
    _rccmController.dispose();
    _licenseController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await ref.read(pmeRepositoryProvider).updatePmeProfile(
            name: _nameController.text.trim(),
            email: _emailController.text.trim(),
            businessName: _businessNameController.text.trim(),
            locationAddress: _addressController.text.trim(),
            locationQuartier: _quartierController.text.trim(),
            locationCommune: _communeController.text.trim(),
            ifu: _ifuController.text.trim(),
            rccm: _rccmController.text.trim(),
            licenseNumber: _licenseController.text.trim(),
          );
      ref.invalidate(pmeProfileProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vos coordonnées ont été mises à jour.'),
          backgroundColor: AppColors.primary,
          duration: Duration(seconds: 2),
        ),
      );
      context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ErrorHandler.getErrorMessage(e)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(pmeProfileProvider);
    final profile = profileAsync.valueOrNull;
    if (!_initialised && profile != null) {
      _initialised = true;
      _nameController.text = profile.name;
      _emailController.text = profile.email;
      _businessNameController.text = profile.businessName ?? '';
      _addressController.text = profile.locationAddress ?? '';
      _quartierController.text = profile.locationQuartier ?? '';
      _communeController.text = profile.locationCommune ?? '';
      _ifuController.text = profile.ifu ?? '';
      _rccmController.text = profile.rccm ?? '';
      _licenseController.text = profile.licenseNumber ?? '';
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Modifier mes coordonnées'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: profileAsync.when(
          data: (_) => SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CustomTextField(
                    controller: _businessNameController,
                    hintText: 'Nom de l’entreprise (raison sociale)',
                    prefixIcon: Icons.business_outlined,
                    validator: (val) => val == null || val.trim().isEmpty
                        ? 'Le nom de l’entreprise est requis'
                        : null,
                  ),
                  const SizedBox(height: 16.0),
                  CustomTextField(
                    controller: _nameController,
                    hintText: 'Nom du responsable',
                    prefixIcon: Icons.person_outline_rounded,
                    validator: (val) => val == null || val.trim().isEmpty
                        ? 'Le nom du responsable est requis'
                        : null,
                  ),
                  const SizedBox(height: 16.0),
                  CustomTextField(
                    controller: _emailController,
                    hintText: 'Adresse email',
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    validator: (val) {
                      final v = val?.trim() ?? '';
                      if (v.isEmpty) return 'L’email est requis';
                      if (!v.contains('@')) return 'Adresse email invalide';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16.0),
                  CustomTextField(
                    controller: _addressController,
                    hintText: 'Adresse',
                    prefixIcon: Icons.home_outlined,
                  ),
                  const SizedBox(height: 16.0),
                  CustomTextField(
                    controller: _quartierController,
                    hintText: 'Quartier',
                    prefixIcon: Icons.location_on_outlined,
                  ),
                  const SizedBox(height: 16.0),
                  CustomTextField(
                    controller: _communeController,
                    hintText: 'Commune',
                    prefixIcon: Icons.location_city_outlined,
                  ),
                  const SizedBox(height: 16.0),
                  CustomTextField(
                    controller: _ifuController,
                    hintText: 'IFU (optionnel)',
                    prefixIcon: Icons.badge_outlined,
                  ),
                  const SizedBox(height: 16.0),
                  CustomTextField(
                    controller: _rccmController,
                    hintText: 'RCCM (optionnel)',
                    prefixIcon: Icons.badge_outlined,
                  ),
                  const SizedBox(height: 16.0),
                  CustomTextField(
                    controller: _licenseController,
                    hintText: 'Numéro de licence (optionnel)',
                    prefixIcon: Icons.badge_outlined,
                  ),
                  const SizedBox(height: 24.0),
                  PrimaryButton(
                    text: 'Enregistrer',
                    isLoading: _isSaving,
                    onPressed: _save,
                  ),
                ],
              ),
            ),
          ),
          loading: () =>
              const Center(child: CircularProgressIndicator(color: AppColors.primary)),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Impossible de charger votre profil : $err',
                      textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => ref.invalidate(pmeProfileProvider),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary),
                    child: const Text('Réessayer',
                        style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
