import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/admin_providers.dart';

/// Accueil administrateur (point 10 de la validation V1).
/// Trois sections : statistiques écosystème, validations PME/ZTT en attente
/// (accepter / refuser), liste des utilisateurs.
/// Données : GET /api/admin/stats et GET /api/admin/users ; validations via
/// PUT /api/mairie/pmes|ztts/:id/validate (rôle admin autorisé).
class AdminHomeScreen extends ConsumerWidget {
  const AdminHomeScreen({super.key});

  String _roleLabel(String role) {
    switch (role.toLowerCase()) {
      case 'citizen':
        return 'Citoyen';
      case 'pme':
        return 'PME';
      case 'ztt':
        return 'ZTT';
      case 'factory':
        return 'Usine';
      case 'mairie':
        return 'Mairie';
      case 'admin':
        return 'Admin';
      case 'collector':
        return 'Collecteur';
      default:
        return role;
    }
  }

  String _validationLabel(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return 'Validé';
      case 'rejected':
        return 'Refusé';
      case 'pending':
      case 'en_attente':
        return 'En attente';
      default:
        return status.isEmpty ? '—' : status;
    }
  }

  Color _validationColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'pending':
      case 'en_attente':
        return Colors.orange;
      default:
        return AppColors.textSecondary;
    }
  }

  Future<void> _validate(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> user,
    bool approved,
  ) async {
    final repository = ref.read(adminRepositoryProvider);
    final id = (user['_id'] ?? '').toString();
    final role = (user['role'] ?? '').toString().toLowerCase();
    final name = (user['name'] ?? user['phone'] ?? '').toString();
    try {
      if (role == 'pme') {
        await repository.validatePme(id, approved: approved);
      } else {
        await repository.validateZtt(id, approved: approved);
      }
      ref.invalidate(adminPendingValidationsProvider);
      ref.invalidate(adminUsersProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              approved
                  ? '$name validé(e) avec succès !'
                  : '$name refusé(e).',
            ),
            backgroundColor: approved ? Colors.green : Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Échec de la validation : $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(adminStatsProvider);
    final pendingAsync = ref.watch(adminPendingValidationsProvider);
    final usersAsync = ref.watch(adminUsersProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFFBFBFB),
      appBar: AppBar(
        title: const Text(
          'Administration',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Déconnexion',
            onPressed: () async {
              await ref.read(authRepositoryProvider).signOut();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(adminStatsProvider);
            ref.invalidate(adminPendingValidationsProvider);
            ref.invalidate(adminUsersProvider);
          },
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Text(
                'Bienvenue, Administrateur',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Pilotage de la plateforme CoVaDeS — Labé',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),

              // ---------- 1. Statistiques écosystème ----------
              const _SectionTitle(title: 'Statistiques de l’écosystème'),
              const SizedBox(height: 12),
              statsAsync.when(
                data: (stats) {
                  final users = stats['users'] as Map<String, dynamic>?;
                  final reports = stats['reports'] as Map<String, dynamic>?;
                  final totalUsers = (users?['total'] as num?)?.toInt() ?? 0;
                  final totalReports =
                      (reports?['total'] as num?)?.toInt() ?? 0;
                  final totalZones = (stats['zones']?['total'] as num?)?.toInt() ?? 0;
                  final totalCategories =
                      (stats['categories']?['total'] as num?)?.toInt() ?? 0;
                  final byRole = (users?['byRole'] as List?)
                          ?.map((e) => Map<String, dynamic>.from(e as Map))
                          .toList() ??
                      [];
                  final byStatus = (reports?['byStatus'] as List?)
                          ?.map((e) => Map<String, dynamic>.from(e as Map))
                          .toList() ??
                      [];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.6,
                        children: [
                          _StatCard(
                            label: 'Utilisateurs',
                            value: '$totalUsers',
                            icon: Icons.people_outline,
                          ),
                          _StatCard(
                            label: 'Signalements',
                            value: '$totalReports',
                            icon: Icons.report_problem_outlined,
                          ),
                          _StatCard(
                            label: 'Zones',
                            value: '$totalZones',
                            icon: Icons.map_outlined,
                          ),
                          _StatCard(
                            label: 'Catégories',
                            value: '$totalCategories',
                            icon: Icons.category_outlined,
                          ),
                        ],
                      ),
                      if (byRole.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text(
                          'Utilisateurs par rôle',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...byRole.map((r) => _BreakdownRow(
                              label: _roleLabel((r['_id'] ?? '').toString()),
                              value: '${(r['count'] as num?)?.toInt() ?? 0}',
                            )),
                      ],
                      if (byStatus.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text(
                          'Signalements par statut',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...byStatus.map((s) => _BreakdownRow(
                              label: (s['_id'] ?? '').toString(),
                              value: '${(s['count'] as num?)?.toInt() ?? 0}',
                            )),
                      ],
                    ],
                  );
                },
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (_, __) => const _ErrorBox(
                  message: 'Impossible de charger les statistiques.',
                ),
              ),
              const SizedBox(height: 24),

              // ---------- 2. Validations en attente ----------
              const _SectionTitle(title: 'Validations en attente'),
              const SizedBox(height: 12),
              pendingAsync.when(
                data: (pending) {
                  if (pending.isEmpty) {
                    return const _EmptyBox(
                      message: 'Aucune validation en attente.',
                    );
                  }
                  return Column(
                    children: pending.map((user) {
                      final name = (user['name'] ?? '').toString();
                      final phone = (user['phone'] ?? '').toString();
                      final role = (user['role'] ?? '').toString();
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      name.isEmpty ? phone : name,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      _roleLabel(role),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                phone,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () => _validate(
                                        context,
                                        ref,
                                        user,
                                        true,
                                      ),
                                      icon: const Icon(Icons.check, size: 18),
                                      label: const Text('Accepter'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                        foregroundColor: Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => _validate(
                                        context,
                                        ref,
                                        user,
                                        false,
                                      ),
                                      icon: const Icon(Icons.close, size: 18),
                                      label: const Text('Refuser'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.red,
                                        side: const BorderSide(
                                          color: Colors.red,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (_, __) => const _ErrorBox(
                  message: 'Impossible de charger les validations.',
                ),
              ),
              const SizedBox(height: 24),

              // ---------- 3. Utilisateurs ----------
              Row(
                children: [
                  const Expanded(
                    child: _SectionTitle(title: 'Utilisateurs'),
                  ),
                  usersAsync.when(
                    data: (users) => Text(
                      '${users.length} comptes',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              usersAsync.when(
                data: (users) {
                  if (users.isEmpty) {
                    return const _EmptyBox(
                      message: 'Aucun utilisateur trouvé.',
                    );
                  }
                  return Column(
                    children: users.map((user) {
                      final name = (user['name'] ?? '').toString();
                      final phone = (user['phone'] ?? '').toString();
                      final role = (user['role'] ?? '').toString();
                      final status = (user['validationStatus'] ??
                              user['pmeInfo']?['validationStatus'] ??
                              user['zttInfo']?['validationStatus'] ??
                              '')
                          .toString();
                      final verified = user['isPhoneVerified'] == true;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                AppColors.primary.withValues(alpha: 0.12),
                            child: Icon(
                              role.toLowerCase() == 'pme'
                                  ? Icons.business_center_outlined
                                  : role.toLowerCase() == 'ztt'
                                      ? Icons.local_shipping_outlined
                                      : role.toLowerCase() == 'factory'
                                          ? Icons.factory_outlined
                                          : role.toLowerCase() == 'mairie'
                                              ? Icons.account_balance_outlined
                                              : role.toLowerCase() == 'admin'
                                                  ? Icons.admin_panel_settings_outlined
                                                  : Icons.person_outline,
                              color: AppColors.primary,
                            ),
                          ),
                          title: Text(
                            name.isEmpty ? phone : name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            '$phone · ${_roleLabel(role)}${verified ? '' : ' · non vérifié'}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _validationColor(status)
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _validationLabel(status),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: _validationColor(status),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (_, __) => const _ErrorBox(
                  message: 'Impossible de charger les utilisateurs.',
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: AppColors.primary.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: AppColors.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  final String label;
  final String value;
  const _BreakdownRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyBox extends StatelessWidget {
  final String message;
  const _EmptyBox({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: const TextStyle(color: AppColors.textSecondary),
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  final String message;
  const _ErrorBox({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: const TextStyle(color: Colors.red),
      ),
    );
  }
}
