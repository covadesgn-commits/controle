import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import '../providers/pme_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../../core/theme/app_colors.dart';

class PmeEntrepriseScreen extends ConsumerStatefulWidget {
  const PmeEntrepriseScreen({super.key});

  @override
  ConsumerState<PmeEntrepriseScreen> createState() => _PmeEntrepriseScreenState();
}

class _PmeEntrepriseScreenState extends ConsumerState<PmeEntrepriseScreen> {
  void _openEditProfileDialog(BuildContext context, dynamic profile) {
    final nameController = TextEditingController(text: profile?.businessName ?? '');
    final ifuController = TextEditingController(text: profile?.ifu ?? '');
    final rccmController = TextEditingController(text: profile?.rccm ?? '');
    final addressController = TextEditingController(text: profile?.locationAddress ?? '');
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: EdgeInsets.only(
            top: 24,
            left: 24,
            right: 24,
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Modifier mes informations',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppColors.textSecondary),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Mettez à jour les coordonnées autorisées de votre structure PME.',
                  style: TextStyle(fontSize: 13, color: AppColors.getTextSecondaryColor(context)),
                ),
                const SizedBox(height: 20),
                _buildFormField(
                  controller: nameController,
                  label: 'Raison sociale / Nom PME',
                  icon: Icons.business_outlined,
                ),
                const SizedBox(height: 14),
                _buildFormField(
                  controller: ifuController,
                  label: 'Numéro IFU',
                  icon: Icons.numbers_outlined,
                ),
                const SizedBox(height: 14),
                _buildFormField(
                  controller: rccmController,
                  label: 'Numéro RCCM',
                  icon: Icons.badge_outlined,
                ),
                const SizedBox(height: 14),
                _buildFormField(
                  controller: addressController,
                  label: 'Adresse du siège / Dépôt',
                  icon: Icons.location_on_outlined,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: isSaving
                        ? null
                        : () async {
                            setModalState(() => isSaving = true);
                            try {
                              final repo = ref.read(pmeRepositoryProvider);
                              await repo.updatePmeProfile({
                                'businessName': nameController.text.trim(),
                                'ifu': ifuController.text.trim(),
                                'rccm': rccmController.text.trim(),
                                'address': addressController.text.trim(),
                              });
                              ref.invalidate(pmeProfileProvider);

                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                              }
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Profil PME mis à jour avec succès !'),
                                    backgroundColor: AppColors.primary,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            } catch (e) {
                              setModalState(() => isSaving = false);
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(
                                    content: Text('Erreur: $e'),
                                    backgroundColor: AppColors.error,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    child: isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Text(
                            'Enregistrer les modifications',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.getTextSecondaryColor(context),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: AppColors.getBackgroundColor(context),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.getBorderColor(context)),
          ),
          child: TextField(
            controller: controller,
            style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
            decoration: InputDecoration(
              prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(pmeProfileProvider);
    final statsAsync = ref.watch(pmeStatsProvider);

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text(
          'Profil Entreprise',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: AppColors.textPrimary),
        ),
        backgroundColor: AppColors.getBackgroundColor(context),
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () => context.push('/pme_notifications'),
            icon: const FaIcon(FontAwesomeIcons.bell, color: AppColors.textPrimary, size: 20),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(pmeProfileProvider);
          ref.invalidate(pmeStatsProvider);
          try {
            await Future.wait([
              ref.read(pmeProfileProvider.future),
              ref.read(pmeStatsProvider.future),
            ]);
          } catch (_) {}
        },
        color: AppColors.primary,
        child: profileAsync.when(
          data: (profile) {
            final String name = profile?.businessName ?? 'Mon Entreprise';
            final String phone = profile?.phone ?? 'Non renseigné';
            final String address = profile?.locationAddress ?? 'Adresse non renseignée';
            final String validationStatus = profile?.validationStatus ?? 'approuvée';
            final String? mairieName = profile?.assignedMairieName;
            final String? zoneName = profile?.zoneName;
            final String? ifu = profile?.ifu;
            final String? rccm = profile?.rccm;
            final String? license = profile?.licenseNumber;
            final String initial = name.isNotEmpty ? name[0].toUpperCase() : 'P';

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Main Company Header Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: AppColors.getSurfaceColor(context),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.getBorderColor(context)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 15,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                initial,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 6),
                                  _buildValidationBadge(validationStatus, mairieName),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Divider(height: 1, color: AppColors.getBorderColor(context)),
                        const SizedBox(height: 16),
                        _buildDetailRow(Icons.phone_android_rounded, 'Contact téléphonique', phone),
                        const SizedBox(height: 12),
                        _buildDetailRow(Icons.location_on_outlined, 'Adresse du siège', address),
                        if (zoneName != null && zoneName.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _buildDetailRow(Icons.map_outlined, 'Zone de couverture', zoneName),
                        ],
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _openEditProfileDialog(context, profile),
                            icon: const Icon(Icons.edit_outlined, size: 16, color: AppColors.primary),
                            label: const Text(
                              'Modifier mes coordonnées',
                              style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 13),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.primary),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Legal & Official Credentials
                  const Text(
                    'Informations légales et agrément',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(20),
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
                      children: [
                        _buildCredentialRow('Numéro IFU', (ifu != null && ifu.isNotEmpty) ? ifu : 'Non renseigné'),
                        const Divider(height: 20),
                        _buildCredentialRow('Registre RCCM', (rccm != null && rccm.isNotEmpty) ? rccm : 'Non renseigné'),
                        const Divider(height: 20),
                        _buildCredentialRow('N° Agrément communal', (license != null && license.isNotEmpty) ? license : 'Conforme CoVaDeS'),
                        const Divider(height: 20),
                        _buildCredentialRow('Mairie de tutelle', (mairieName != null && mairieName.isNotEmpty) ? mairieName : 'Mairie de rattachement'),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Shortcuts to Finances & Subscriptions
                  const Text(
                    'Abonnement et Finances CoVaDeS',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => context.push('/pme_finances'),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(Icons.account_balance_wallet_outlined, color: Colors.white, size: 24),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Tableau de bord financier',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                                ),
                                const SizedBox(height: 2),
                                statsAsync.maybeWhen(
                                  data: (stats) => Text(
                                    '${stats.activeClients} abonnés • Solde disponible',
                                    style: TextStyle(color: AppColors.getTextSecondaryColor(context), fontSize: 13),
                                  ),
                                  orElse: () => Text(
                                    'Consulter solde, abonnés et encaissements',
                                    style: TextStyle(color: AppColors.getTextSecondaryColor(context), fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: AppColors.primary),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // App Settings & Preferences
                  const Text(
                    'Paramètres de l\'application',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.getSurfaceColor(context),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.getBorderColor(context)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _buildActionTile(
                          icon: Icons.language_outlined,
                          title: 'Langue de l\'application',
                          subtitle: 'Français (Guinée)',
                          onTap: () {},
                        ),
                        Divider(height: 1, indent: 56, color: AppColors.getBorderColor(context)),
                        _buildActionTile(
                          icon: Icons.security_outlined,
                          title: 'Confidentialité et données',
                          subtitle: 'Sécurisé par CoVaDeS',
                          onTap: () {},
                        ),
                        Divider(height: 1, indent: 56, color: AppColors.getBorderColor(context)),
                        _buildActionTile(
                          icon: Icons.info_outline,
                          title: 'À propos de CoVaDeS PME',
                          subtitle: 'Version 2.0.0 (Production)',
                          onTap: () {},
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 36),

                  // Logout Button
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            title: const Text('Déconnexion'),
                            content: const Text('Voulez-vous vraiment vous déconnecter de votre compte PME ?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('Annuler', style: TextStyle(color: Colors.grey)),
                              ),
                              ElevatedButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                                child: const Text('Déconnexion', style: TextStyle(color: Colors.white)),
                              ),
                            ],
                          ),
                        );

                        if (confirm == true) {
                          await ref.read(authRepositoryProvider).signOut();
                          if (context.mounted) {
                            context.go('/login');
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error.withValues(alpha: 0.08),
                        foregroundColor: AppColors.error,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: AppColors.error, width: 1.2),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.logout_rounded, size: 20),
                          SizedBox(width: 10),
                          Text(
                            'Déconnexion de l\'espace PME',
                            style: TextStyle(
                              fontSize: 15,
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
            );
          },
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.grey),
                  const SizedBox(height: 12),
                  Text('Erreur de chargement: $err', textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => ref.invalidate(pmeProfileProvider),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                    child: const Text('Réessayer', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildValidationBadge(String status, String? mairieName) {
    Color bg;
    Color fg;
    String label;
    IconData icon;

    switch (status.toLowerCase()) {
      case 'approuvée':
      case 'approuve':
      case 'validee':
      case 'validée':
        bg = const Color(0xFFE8F5E9);
        fg = const Color(0xFF2E7D32);
        label = mairieName != null ? 'Validé par $mairieName' : 'Agréé par la mairie';
        icon = Icons.verified;
        break;
      case 'en_attente':
      case 'pending':
        bg = const Color(0xFFFFF8E1);
        fg = const Color(0xFFF57F17);
        label = 'En attente de validation';
        icon = Icons.schedule;
        break;
      case 'rejetée':
      case 'rejetee':
      case 'rejete':
        bg = const Color(0xFFFFEBEE);
        fg = const Color(0xFFC62828);
        label = 'Dossier non validé';
        icon = Icons.cancel;
        break;
      default:
        bg = const Color(0xFFE8F5E9);
        fg = const Color(0xFF2E7D32);
        label = 'PME Agréée';
        icon = Icons.verified;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 11, color: AppColors.getTextSecondaryColor(context)),
              ),
              Text(
                value,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCredentialRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 13, color: AppColors.getTextSecondaryColor(context)),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.getBackgroundColor(context),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppColors.primary, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
      ),
      subtitle: subtitle != null
          ? Text(subtitle, style: TextStyle(fontSize: 12, color: AppColors.getTextSecondaryColor(context)))
          : null,
      trailing: Icon(Icons.chevron_right_rounded, color: AppColors.getTextSecondaryColor(context), size: 20),
      onTap: onTap,
    );
  }
}
