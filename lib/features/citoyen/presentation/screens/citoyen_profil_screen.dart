import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/guinea_geography.dart';
import '../../../../core/providers/locale_provider.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/error_handler.dart';
import '../../../../shared/widgets/covades_animated_entry.dart';
import '../../../../shared/widgets/covades_state_view.dart';
import '../../../../shared/widgets/covades_status_badge.dart';
import '../../../abonnements/data/models/abonnement_model.dart';
import '../../../abonnements/domain/repositories/abonnement_repository.dart';
import '../../../abonnements/presentation/providers/abonnement_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/citoyen_repository.dart';
import '../providers/citoyen_providers.dart';

class CitoyenProfilScreen extends ConsumerStatefulWidget {
  const CitoyenProfilScreen({super.key});

  @override
  ConsumerState<CitoyenProfilScreen> createState() => _CitoyenProfilScreenState();
}

class _CitoyenProfilScreenState extends ConsumerState<CitoyenProfilScreen> {
  bool _isCancelling = false;
  final _dateFormat = DateFormat('dd/MM/yyyy');

  Future<void> _confirmCancelSubscription(AbonnementModel abonnement) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Résilier l\'abonnement'),
        content: Text(
          'Voulez-vous vraiment résilier votre abonnement à ${abonnement.pmeName ?? 'cette PME'} ?\n\n'
          'Vous ne pourrez plus signaler de déchets assignés à cette PME tant qu\'un nouvel abonnement n\'est pas souscrit.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Résilier', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isCancelling = true);
    try {
      await ref.read(abonnementRepositoryProvider).cancelActiveAbonnement();
      ref.invalidate(activeAbonnementProvider);
      ref.invalidate(activePMESubscriptionProvider);
      ref.invalidate(recentSubscriptionsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Abonnement résilié avec succès.'),
            backgroundColor: Colors.green.shade600,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } on NoActiveSubscriptionException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Aucun abonnement actif à résilier.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isCancelling = false);
    }
  }

  void _showContributeDialog() {
    int selectedAmount = 10000;
    final customController = TextEditingController();
    const omNumber = '621 84 61 71';
    const omRaw = '621846171';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final currencyFormat = NumberFormat('#,###', 'fr_FR');
          final activeAmount = customController.text.isNotEmpty
              ? (int.tryParse(customController.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? selectedAmount)
              : selectedAmount;

          return Container(
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 24,
              bottom: MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            decoration: BoxDecoration(
              color: AppColors.getSurfaceColor(context),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: AppColors.getBorderColor(context),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.volunteer_activism, color: AppColors.primary, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Contribuer à CoVaDeS',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.getTextPrimaryColor(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'CoVaDeS est un projet citoyen dédié à l\'assainissement urbain et la valorisation des déchets en Guinée. Votre contribution soutient directement les équipes locales de collecte.',
                    style: TextStyle(fontSize: 13, height: 1.4, color: AppColors.getTextSecondaryColor(context)),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.getBackgroundColor(context),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.getBorderColor(context)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.phone_android, color: Color(0xFFFF6600), size: 26),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Numéro Orange Money officiel', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                              SizedBox(height: 2),
                              Text(omNumber, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFFFF6600), letterSpacing: 1.1)),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy, color: AppColors.primary, size: 20),
                          tooltip: 'Copier le numéro',
                          onPressed: () {
                            Clipboard.setData(const ClipboardData(text: omRaw));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Numéro $omNumber copié !'),
                                backgroundColor: AppColors.primary,
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Montant de votre contribution (GNF)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.getTextPrimaryColor(context)),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [5000, 10000, 20000, 50000].map((amt) {
                      final isSelected = selectedAmount == amt && customController.text.isEmpty;
                      return ChoiceChip(
                        label: Text('${currencyFormat.format(amt)} GNF'),
                        selected: isSelected,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : AppColors.getTextPrimaryColor(context),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        onSelected: (sel) {
                          if (sel) {
                            setModalState(() {
                              selectedAmount = amt;
                              customController.clear();
                            });
                          }
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: customController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Autre montant libre (GNF)',
                      prefixIcon: const Icon(Icons.edit_outlined, size: 18),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    ),
                    onChanged: (_) => setModalState(() {}),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3E0),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFFB74D)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, color: Color(0xFFE65100), size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Code USSD direct : *144*2*1*$omRaw*$activeAmount#',
                            style: const TextStyle(fontSize: 12, color: Color(0xFFE65100), fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Clipboard.setData(const ClipboardData(text: omRaw));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Numéro $omNumber copié. Merci pour votre don de ${currencyFormat.format(activeAmount)} GNF !'),
                            backgroundColor: AppColors.primary,
                          ),
                        );
                      },
                      icon: const Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
                      label: Text('Contribuer (${currencyFormat.format(activeAmount)} GNF)', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showThemeDialog(ThemeMode currentMode) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.getSurfaceColor(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Thème de l\'application', style: TextStyle(fontWeight: FontWeight.bold)),
        content: RadioGroup<ThemeMode>(
          groupValue: currentMode,
          onChanged: (mode) {
            if (mode != null) {
              ref.read(themeModeProvider.notifier).setThemeMode(mode);
              Navigator.pop(ctx);
            }
          },
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile<ThemeMode>(
                value: ThemeMode.light,
                title: Text('Mode Clair'),
                activeColor: AppColors.primary,
              ),
              RadioListTile<ThemeMode>(
                value: ThemeMode.dark,
                title: Text('Mode Sombre'),
                activeColor: AppColors.primary,
              ),
              RadioListTile<ThemeMode>(
                value: ThemeMode.system,
                title: Text('Système (Automatique)'),
                activeColor: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLanguageDialog(Locale currentLocale) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.getSurfaceColor(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Langue / Language', style: TextStyle(fontWeight: FontWeight.bold)),
        content: RadioGroup<String>(
          groupValue: currentLocale.languageCode,
          onChanged: (code) {
            if (code != null) {
              ref.read(localeProvider.notifier).setLocale(code);
              Navigator.pop(ctx);
            }
          },
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile<String>(
                value: 'fr',
                title: Text('Français (Guinée) 🇬🇳'),
                activeColor: AppColors.primary,
              ),
              RadioListTile<String>(
                value: 'en',
                title: Text('English 🇬🇧'),
                activeColor: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showRatingDialog() {
    int rating = 5;
    final commentController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.getSurfaceColor(context),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Noter l’application CoVaDeS', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Votre avis compte pour améliorer la propreté de notre cadre de vie.', style: TextStyle(fontSize: 13)),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final starIndex = index + 1;
                  return IconButton(
                    icon: Icon(
                      starIndex <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: Colors.amber,
                      size: 32,
                    ),
                    onPressed: () => setDialogState(() => rating = starIndex),
                  );
                }),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: commentController,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: 'Votre commentaire (optionnel)...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.all(12),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Merci pour votre note de $rating/5 étoiles !'),
                    backgroundColor: AppColors.primary,
                  ),
                );
              },
              child: const Text('Envoyer', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _showFeedbackDialog() {
    final feedbackController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.getSurfaceColor(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Avis et commentaires', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Une idée ou un problème à signaler ? Partagez vos suggestions avec l\'équipe technique CoVaDeS.', style: TextStyle(fontSize: 13)),
            const SizedBox(height: 14),
            TextField(
              controller: feedbackController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Décrivez votre suggestion ou remarque...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Merci ! Votre avis a été transmis à l\'équipe CoVaDeS.'),
                  backgroundColor: AppColors.primary,
                ),
              );
            },
            child: const Text('Envoyer', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showEditProfileDialog(Map<String, dynamic>? profile) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: (profile?['name'] ?? '').toString());
    final emailCtrl = TextEditingController(text: (profile?['email'] ?? '').toString());
    final quartierCtrl = TextEditingController(
      text: (profile?['quartier'] ?? profile?['location_quartier'] ?? '').toString(),
    );
    final addressCtrl = TextEditingController(
      text: (profile?['address'] ?? profile?['location_address'] ?? '').toString(),
    );

    final rawCity = (profile?['city'] ?? 'Conakry').toString();
    String selectedCity = GuineaGeography.cities.contains(rawCity) ? rawCity : 'Conakry';
    final rawCommune = (profile?['commune'] ?? profile?['location_commune'] ?? '').toString();
    final initialCommunes = GuineaGeography.getCommunesForCity(selectedCity);
    String selectedCommune = initialCommunes.contains(rawCommune)
        ? rawCommune
        : (initialCommunes.isNotEmpty ? initialCommunes.first : 'Kaloum');
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) {
          final availableCommunes = GuineaGeography.getCommunesForCity(selectedCity);
          return Padding(
            padding: EdgeInsets.only(
              left: AppSpacing.xxl,
              right: AppSpacing.xxl,
              top: AppSpacing.xxl,
              bottom: MediaQuery.of(modalCtx).viewInsets.bottom + AppSpacing.xxl,
            ),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Modifier mon profil', style: Theme.of(modalCtx).textTheme.titleLarge),
                    const SizedBox(height: AppSpacing.lg),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Nom complet *'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Nom requis' : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCity,
                      decoration: const InputDecoration(labelText: 'Ville'),
                      items: GuineaGeography.cities
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setModalState(() {
                            selectedCity = v;
                            final list = GuineaGeography.getCommunesForCity(v);
                            if (list.isNotEmpty) selectedCommune = list.first;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<String>(
                      initialValue: availableCommunes.contains(selectedCommune)
                          ? selectedCommune
                          : (availableCommunes.isNotEmpty ? availableCommunes.first : null),
                      decoration: const InputDecoration(labelText: 'Commune'),
                      items: availableCommunes
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => selectedCommune = v);
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: quartierCtrl,
                      decoration: const InputDecoration(labelText: 'Quartier'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: addressCtrl,
                      decoration: const InputDecoration(labelText: 'Adresse / Repère'),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    ElevatedButton(
                      onPressed: isSaving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setModalState(() => isSaving = true);
                              try {
                                await ref.read(citoyenRepositoryProvider).updateProfile(
                                      name: nameCtrl.text.trim(),
                                      email: emailCtrl.text.trim(),
                                      location: {
                                        'city': selectedCity,
                                        'commune': selectedCommune,
                                        'quartier': quartierCtrl.text.trim(),
                                        'address': addressCtrl.text.trim(),
                                      },
                                    );
                                ref.invalidate(userProfileProvider);
                                if (modalCtx.mounted) Navigator.pop(modalCtx);
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Profil mis à jour avec succès.'),
                                      backgroundColor: AppColors.primary,
                                    ),
                                  );
                                }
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
                                if (modalCtx.mounted) setModalState(() => isSaving = false);
                              }
                            },
                      child: isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(color: AppColors.white, strokeWidth: 2),
                            )
                          : const Text('Enregistrer'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showChangePasswordDialog() {
    final formKey = GlobalKey<FormState>();
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.xxl,
            right: AppSpacing.xxl,
            top: AppSpacing.xxl,
            bottom: MediaQuery.of(modalCtx).viewInsets.bottom + AppSpacing.xxl,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Changer mon mot de passe', style: Theme.of(modalCtx).textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.lg),
                  TextFormField(
                    controller: currentCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Mot de passe actuel *'),
                    validator: (v) => (v == null || v.isEmpty) ? 'Champ requis' : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: newCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Nouveau mot de passe *'),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Champ requis';
                      if (v.length < 6) return 'Au moins 6 caractères requis';
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: confirmCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Confirmer le mot de passe *'),
                    validator: (v) =>
                        v != newCtrl.text ? 'Les mots de passe ne correspondent pas' : null,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  ElevatedButton(
                    onPressed: isSaving
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) return;
                            setModalState(() => isSaving = true);
                            try {
                              final msg = await ref.read(citoyenRepositoryProvider).changePassword(
                                    currentPassword: currentCtrl.text,
                                    newPassword: newCtrl.text,
                                  );
                              if (modalCtx.mounted) Navigator.pop(modalCtx);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(msg),
                                    backgroundColor: AppColors.primary,
                                  ),
                                );
                              }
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
                              if (modalCtx.mounted) setModalState(() => isSaving = false);
                            }
                          },
                    child: isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(color: AppColors.white, strokeWidth: 2),
                          )
                        : const Text('Mettre à jour'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userProfileAsync = ref.watch(userProfileProvider);
    final reportCountAsync = ref.watch(reportCountProvider);
    final activeAbonnementAsync = ref.watch(activeAbonnementProvider);
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);

    String themeLabel = 'Mode Clair';
    if (themeMode == ThemeMode.dark) themeLabel = 'Mode Sombre';
    if (themeMode == ThemeMode.system) themeLabel = 'Système (Automatique)';
    final String localeLabel = locale.languageCode == 'en' ? 'English 🇬🇧' : 'Français 🇬🇳';

    return userProfileAsync.when(
      data: (profile) {
        final String name = profile?['name'] ?? 'Utilisateur';
        final String phone = profile?['phone'] ?? 'Non renseigné';
        final location = profile?['location'] as Map<String, dynamic>?;
        final city = location?['city'] ?? profile?['city'] ?? 'Guinée';
        final commune = location?['commune'] ?? profile?['commune'] ?? '';
        final locationDisplay = commune.isNotEmpty ? '$commune, $city' : city;
        final String initial = name.isNotEmpty ? name[0].toUpperCase() : 'U';

        return Scaffold(
          appBar: AppBar(
            title: const Text('Mon Profil'),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
            child: CovadesAnimatedEntry(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // User Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.xxl),
                    decoration: AppDecorations.surfaceCard(context, radius: AppRadius.xxl),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                initial,
                                style: const TextStyle(
                                  color: AppColors.white,
                                  fontSize: 30,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xl),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: Theme.of(context).textTheme.titleLarge,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 6),
                                  const CovadesStatusBadge(
                                    status: 'active',
                                    customLabel: 'Compte Citoyen',
                                    compact: true,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Modifier le profil',
                              onPressed: () => _showEditProfileDialog(profile),
                              icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        const Divider(height: 1),
                        const SizedBox(height: AppSpacing.xxl),
                        _buildProfileDetailRow(context, Icons.phone_android_rounded, phone, label: 'Contact'),
                        const SizedBox(height: AppSpacing.lg),
                        _buildProfileDetailRow(context, Icons.location_on_outlined, locationDisplay, label: 'Localisation'),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.xxl),

                  // Stats Section
                  Text('Mes Statistiques', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        context,
                        title: 'Signalements',
                        value: reportCountAsync.when(
                          data: (count) => count.toString(),
                          loading: () => '...',
                          error: (_, __) => '?',
                        ),
                        icon: Icons.report_problem_outlined,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildStatCard(
                        context,
                        title: 'Abonnement',
                        value: activeAbonnementAsync.when(
                          data: (ab) => ab?.pmeName ?? 'Aucun',
                          loading: () => '...',
                          error: (_, __) => '?',
                        ),
                        icon: Icons.business_center_outlined,
                        isSmall: true,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                _buildSubscriptionSection(context, activeAbonnementAsync),

                const SizedBox(height: AppSpacing.xxl),
                Text('Compte & Sécurité', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppSpacing.md),
                Container(
                  decoration: AppDecorations.surfaceCard(context, radius: AppRadius.xl),
                  child: Column(
                    children: [
                      _buildActionTile(
                        context,
                        icon: Icons.manage_accounts_outlined,
                        title: 'Modifier mes informations',
                        subtitle: 'Nom, email et localisation',
                        onTap: () => _showEditProfileDialog(profile),
                      ),
                      _divider(context),
                      _buildActionTile(
                        context,
                        icon: Icons.lock_reset_rounded,
                        title: 'Changer mon mot de passe',
                        subtitle: 'Sécuriser votre accès CoVaDeS',
                        onTap: _showChangePasswordDialog,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.xxl),
                Text('Engagement CoVaDeS', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppSpacing.md),
                Container(
                  decoration: AppDecorations.surfaceCard(context, radius: AppRadius.xl),
                  child: Column(
                    children: [
                      _buildActionTile(
                        context,
                        icon: Icons.volunteer_activism_outlined,
                        title: 'Contribuer à CoVaDeS',
                        subtitle: 'Orange Money 621 84 61 71',
                        onTap: _showContributeDialog,
                      ),
                      _divider(context),
                      _buildActionTile(
                        context,
                        icon: Icons.star_outline_rounded,
                        title: 'Noter l’application',
                        onTap: _showRatingDialog,
                      ),
                      _divider(context),
                      _buildActionTile(
                        context,
                        icon: Icons.chat_bubble_outline_rounded,
                        title: 'Avis et commentaires',
                        onTap: _showFeedbackDialog,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.xxl),
                Text('Préférences', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppSpacing.md),
                Container(
                  decoration: AppDecorations.surfaceCard(context, radius: AppRadius.xl),
                  child: Column(
                    children: [
                      _buildActionTile(
                        context,
                        icon: Icons.language_outlined,
                        title: 'Langue',
                        subtitle: localeLabel,
                        onTap: () => _showLanguageDialog(locale),
                      ),
                      _divider(context),
                      _buildActionTile(
                        context,
                        icon: Icons.palette_outlined,
                        title: 'Thème de l\'application',
                        subtitle: themeLabel,
                        onTap: () => _showThemeDialog(themeMode),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 48),
                
                // Logout Button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () async {
                      await ref.read(authRepositoryProvider).signOut();
                      if (context.mounted) {
                        context.go('/login');
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                      foregroundColor: AppColors.primary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: AppColors.primary, width: 1.5),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.logout_rounded, size: 20),
                        SizedBox(width: 12),
                        Text(
                          'Déconnexion',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
            ),
          ),
        );
      },
      loading: () => const Scaffold(body: CovadesLoadingView(itemCount: 4, itemHeight: 96)),
      error: (err, stack) => Scaffold(
        body: CovadesErrorView(
          message: 'Impossible de charger votre profil : $err',
          onRetry: () => ref.invalidate(userProfileProvider),
        ),
      ),
    );
  }

  Widget _buildSubscriptionSection(BuildContext context, AsyncValue<AbonnementModel?> abonnementAsync) {
    return abonnementAsync.when(
      data: (abonnement) {
        if (abonnement == null) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.getSurfaceColor(context),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.getBorderColor(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mon abonnement PME',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Aucun abonnement actif.',
                  style: TextStyle(color: AppColors.getTextSecondaryColor(context)),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => context.push('/subscription'),
                    child: const Text('S\'abonner à une PME', style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
          );
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.getSurfaceColor(context),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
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
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.business, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Mon abonnement PME',
                          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                        Text(
                          abonnement.pmeName ?? 'PME',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Actif',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green.shade700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 12),
              _buildSubDetail('Montant', '${abonnement.montant.toStringAsFixed(0)} GNF / mois'),
              if (abonnement.dateExpiration != null)
                _buildSubDetail('Expire le', _dateFormat.format(abonnement.dateExpiration!)),
              if (abonnement.datePaiement != null)
                _buildSubDetail('Dernier paiement', _dateFormat.format(abonnement.datePaiement!)),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _isCancelling ? null : () => _confirmCancelSubscription(abonnement),
                  child: _isCancelling
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.error),
                        )
                      : const Text('Résilier mon abonnement'),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const SizedBox(
        height: 80,
        child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      ),
      error: (err, _) => Text('Erreur abonnement: $err'),
    );
  }

  Widget _buildSubDetail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileDetailRow(BuildContext context, IconData icon, String text, {String? label}) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.getSurfaceColor(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.getBorderColor(context)),
          ),
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (label != null)
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.getTextSecondaryColor(context),
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  text,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    bool isSmall = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: AppDecorations.surfaceCard(context, radius: AppRadius.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 24),
          const SizedBox(height: AppSpacing.lg),
          Text(
            value,
            style: TextStyle(
              fontSize: isSmall && value.length > 10 ? 16 : 22,
              fontWeight: FontWeight.bold,
              color: AppColors.getTextPrimaryColor(context),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.xs),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.getSubtleSurfaceColor(context),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.getTextPrimaryColor(context), size: 20),
        ),
        title: Text(
          title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle,
                style: TextStyle(fontSize: 13, color: AppColors.getTextSecondaryColor(context)),
              )
            : null,
        trailing: Icon(Icons.chevron_right_rounded, color: AppColors.getTextSecondaryColor(context), size: 20),
        onTap: onTap,
      ),
    );
  }

  Widget _divider(BuildContext context) => Divider(height: 1, indent: 60, color: AppColors.getBorderColor(context));
}
