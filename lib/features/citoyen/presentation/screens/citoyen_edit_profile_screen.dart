import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/error_handler.dart';
import '../../../../shared/widgets/custom_text_field.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../providers/citoyen_providers.dart';

/// Écran « Modifier mes informations » (citoyen) :
/// formulaire pré-rempli depuis le profil, sauvegarde via
/// PUT /api/auth/profile (nom, email, localisation).
class CitoyenEditProfileScreen extends ConsumerStatefulWidget {
  const CitoyenEditProfileScreen({super.key});

  @override
  ConsumerState<CitoyenEditProfileScreen> createState() =>
      _CitoyenEditProfileScreenState();
}

class _CitoyenEditProfileScreenState
    extends ConsumerState<CitoyenEditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _quartierController = TextEditingController();
  final _communeController = TextEditingController();

  bool _isSaving = false;
  bool _initialised = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _quartierController.dispose();
    _communeController.dispose();
    super.dispose();
  }

  void _fillFromProfile(Map<String, dynamic>? profile) {
    if (_initialised || profile == null) return;
    _initialised = true;
    _nameController.text = (profile['name'] ?? '').toString();
    _emailController.text = (profile['email'] ?? '').toString();
    _addressController.text = (profile['location_address'] ?? '').toString();
    _quartierController.text = (profile['location_quartier'] ?? '').toString();
    _communeController.text = (profile['location_commune'] ?? '').toString();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await ref.read(authRepositoryProvider).updateProfile(
            name: _nameController.text.trim(),
            email: _emailController.text.trim(),
            location: {
              'address': _addressController.text.trim(),
              'quartier': _quartierController.text.trim(),
              'commune': _communeController.text.trim(),
            },
          );
      ref.invalidate(userProfileProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vos informations ont été mises à jour.'),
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
    final profileAsync = ref.watch(userProfileProvider);
    _fillFromProfile(profileAsync.valueOrNull);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Modifier mes informations'),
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
                    controller: _nameController,
                    hintText: 'Nom complet',
                    prefixIcon: Icons.person_outline_rounded,
                    validator: (val) => val == null || val.trim().isEmpty
                        ? 'Le nom est requis'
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
                    onPressed: () => ref.invalidate(userProfileProvider),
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
