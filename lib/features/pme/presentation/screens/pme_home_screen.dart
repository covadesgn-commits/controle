import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/models/pme_models.dart';
import '../providers/pme_providers.dart';

class PmeHomeScreen extends ConsumerStatefulWidget {
  const PmeHomeScreen({super.key});

  @override
  ConsumerState<PmeHomeScreen> createState() => _PmeHomeScreenState();
}

class _PmeHomeScreenState extends ConsumerState<PmeHomeScreen> {
  bool _isBalanceVisible = false;
  final _dateFormat = DateFormat('dd/MM/yyyy HH:mm');

  @override
  Widget build(BuildContext context) {
    final reportsStreamAsync = ref.watch(pmeReportsStreamProvider);
    final statsAsync = ref.watch(pmeStatsProvider);
    final paymentHistoryAsync = ref.watch(pmePaymentHistoryProvider);

    ref.listen(pmeReportsStreamProvider, (previous, next) {
      if (next.hasValue && previous?.hasValue == true) {
        if (next.value!.length > (previous?.value?.length ?? 0)) {
          _showSnack('Nouveau signalement reçu !', Icons.notifications_active);
        }
      }
    });

    ref.listen(pmeSubscriptionsStreamProvider, (previous, next) {
      if (next.hasValue && previous?.hasValue == true) {
        if (next.value!.length > (previous?.value?.length ?? 0)) {
          ref.invalidate(pmeStatsProvider);
          _showSnack('Nouvel abonnement citoyen !', Icons.person_add);
        }
      }
    });

    ref.listen(pmePaiementsStreamProvider, (previous, next) {
      if (next.hasValue && previous?.hasValue == true) {
        if (next.value!.length > (previous?.value?.length ?? 0)) {
          ref.invalidate(pmeStatsProvider);
          ref.invalidate(pmePaymentHistoryProvider);
          _showSnack('Nouveau paiement reçu !', Icons.payments);
        }
      }
    });

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    _buildBalanceCard(statsAsync),
                    const SizedBox(height: 28),
                    _buildSectionTitle('Revenus'),
                    const SizedBox(height: 12),
                    _buildRevenueGrid(statsAsync),
                    const SizedBox(height: 28),
                    _buildSectionTitle('Abonnés'),
                    const SizedBox(height: 12),
                    _buildSubscribersGrid(statsAsync),
                    const SizedBox(height: 28),
                    _buildSectionTitle('Historique des paiements'),
                    const SizedBox(height: 12),
                    _buildPaymentHistory(paymentHistoryAsync),
                    const SizedBox(height: 28),
                    _buildSectionTitle('Activités récentes'),
                    const SizedBox(height: 12),
                    _buildRecentActivities(reportsStreamAsync),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSnack(String message, IconData icon) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Tableau de bord',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.getTextPrimaryColor(context),
            ),
          ),
          IconButton(
            onPressed: () {},
            icon: FaIcon(FontAwesomeIcons.bell, color: AppColors.getTextPrimaryColor(context), size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCard(AsyncValue<PmeStats> statsAsync) {
    return statsAsync.when(
      data: (stats) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.3),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.account_balance_wallet, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Solde PME',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isBalanceVisible
                            ? '${stats.totalBalance.toStringAsFixed(0)} GNF'
                            : '•••••• GNF',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _isBalanceVisible = !_isBalanceVisible),
                  icon: Icon(
                    _isBalanceVisible ? Icons.visibility_off : Icons.visibility,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      error: (err, _) => Text('Erreur: $err'),
    );
  }

  Widget _buildRevenueGrid(AsyncValue<PmeStats> statsAsync) {
    return statsAsync.when(
      data: (stats) => Row(
        children: [
          Expanded(child: _buildStatCard('Aujourd\'hui', '${stats.dailyRevenue.toStringAsFixed(0)} GNF', Icons.today)),
          const SizedBox(width: 12),
          Expanded(child: _buildStatCard('Ce mois', '${stats.monthlyRevenue.toStringAsFixed(0)} GNF', Icons.calendar_month)),
          const SizedBox(width: 12),
          Expanded(child: _buildStatCard('Total', '${stats.totalRevenue.toStringAsFixed(0)} GNF', Icons.savings)),
        ],
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Text('Erreur: $err'),
    );
  }

  Widget _buildSubscribersGrid(AsyncValue<PmeStats> statsAsync) {
    return statsAsync.when(
      data: (stats) => Row(
        children: [
          Expanded(child: _buildStatCard('Total', '${stats.activeClients}', Icons.people)),
          const SizedBox(width: 12),
          Expanded(child: _buildStatCard('Nouveaux', '${stats.newSubscribersThisMonth}', Icons.person_add_alt)),
          const SizedBox(width: 12),
          Expanded(child: _buildStatCard('Expirés', '${stats.expiredSubscriptions}', Icons.person_off)),
        ],
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Text('Erreur: $err'),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.getSurfaceColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.getBorderColor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(label, style: TextStyle(fontSize: 11, color: AppColors.getTextSecondaryColor(context))),
        ],
      ),
    );
  }

  Widget _buildPaymentHistory(AsyncValue<List<PmePaymentHistoryItem>> historyAsync) {
    return historyAsync.when(
      data: (payments) {
        if (payments.isEmpty) {
          return _emptyBox('Aucun paiement reçu pour le moment');
        }

        return Container(
          decoration: BoxDecoration(
            color: AppColors.getSurfaceColor(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.getBorderColor(context)),
          ),
          child: Column(
            children: payments.take(10).map((p) {
              final isLast = payments.indexOf(p) == (payments.length > 10 ? 9 : payments.length - 1);
              return Column(
                children: [
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                      child: const Icon(Icons.payment, color: AppColors.primary, size: 20),
                    ),
                    title: Text(
                      p.citoyenName ?? 'Citoyen',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    subtitle: Text(
                      p.createdAt != null ? _dateFormat.format(p.createdAt!) : '-',
                      style: TextStyle(fontSize: 12, color: AppColors.getTextSecondaryColor(context)),
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${p.montant.toStringAsFixed(0)} GNF',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        Text(
                          _statutLabel(p.statut),
                          style: TextStyle(
                            fontSize: 11,
                            color: p.statut == 'completed' ? Colors.green : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isLast) Divider(height: 1, indent: 72, color: AppColors.getBorderColor(context)),
                ],
              );
            }).toList(),
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Text('Erreur: $err'),
    );
  }

  String _statutLabel(String statut) {
    switch (statut) {
      case 'completed':
        return 'Payé';
      case 'pending':
        return 'En attente';
      case 'failed':
        return 'Échoué';
      default:
        return statut;
    }
  }

  Widget _emptyBox(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.getSurfaceColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.getBorderColor(context)),
      ),
      child: Center(
        child: Text(message, style: TextStyle(color: AppColors.getTextSecondaryColor(context))),
      ),
    );
  }

  Widget _buildRecentActivities(AsyncValue<List<Map<String, dynamic>>> reportsAsync) {
    return reportsAsync.when(
      data: (reports) {
        if (reports.isEmpty) return _emptyBox('Aucune activité récente');

        final sortedReports = List<Map<String, dynamic>>.from(reports);
        sortedReports.sort((a, b) {
          final dateA = a['createdat'] != null ? DateTime.parse(a['createdat']) : DateTime(0);
          final dateB = b['createdat'] != null ? DateTime.parse(b['createdat']) : DateTime(0);
          return dateB.compareTo(dateA);
        });

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.getSurfaceColor(context),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.getBorderColor(context)),
          ),
          child: Column(
            children: sortedReports.take(5).map((report) {
              final isLast = sortedReports.indexOf(report) == (sortedReports.length > 5 ? 4 : sortedReports.length - 1);
              return Column(
                children: [
                  _buildActivityItem(
                    'Signalement: ${report['category'] ?? 'Inconnu'}',
                    'Statut: ${report['status'] ?? 'En attente'}',
                    report['status'] == 'reçu',
                  ),
                  if (!isLast) Divider(height: 24, indent: 26, color: AppColors.getBorderColor(context)),
                ],
              );
            }).toList(),
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Text('Erreur: $err'),
    );
  }

  Widget _buildActivityItem(String title, String subtitle, bool isUrgent) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 6),
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: isUrgent ? AppColors.primary : AppColors.getBorderColor(context),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              Text(subtitle, style: TextStyle(color: AppColors.getTextSecondaryColor(context), fontSize: 12)),
            ],
          ),
        ),
      ],
    );
  }
}
