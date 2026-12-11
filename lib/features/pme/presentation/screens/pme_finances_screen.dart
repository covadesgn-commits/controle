import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/french_labels.dart';
import '../../domain/models/pme_models.dart';
import '../providers/pme_providers.dart';

class PmeFinancesScreen extends ConsumerStatefulWidget {
  const PmeFinancesScreen({super.key});

  @override
  ConsumerState<PmeFinancesScreen> createState() => _PmeFinancesScreenState();
}

class _PmeFinancesScreenState extends ConsumerState<PmeFinancesScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isBalanceVisible = true;
  final _currencyFormat = NumberFormat('#,###', 'fr_FR');
  final _dateFormat = DateFormat('dd/MM/yyyy HH:mm', 'fr_FR');
  final _dayFormat = DateFormat('dd MMMM yyyy', 'fr_FR');

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _makePhoneCall(String phone) async {
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final statsAsync = ref.watch(pmeStatsProvider);
    final clientsAsync = ref.watch(pmeClientsProvider);
    final paymentHistoryAsync = ref.watch(pmePaymentHistoryProvider);
    final invoicesAsync = ref.watch(pmeInvoicesProvider);

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Gestion Financière',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            icon: const Icon(Icons.refresh, color: AppColors.primary),
            onPressed: () {
              ref.invalidate(pmeStatsProvider);
              ref.invalidate(pmeClientsProvider);
              ref.invalidate(pmePaymentHistoryProvider);
              ref.invalidate(pmeInvoicesProvider);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(pmeStatsProvider);
          ref.invalidate(pmeClientsProvider);
          ref.invalidate(pmePaymentHistoryProvider);
          ref.invalidate(pmeInvoicesProvider);
        },
        color: AppColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Solde disponible card
              _buildBalanceCard(statsAsync),
              const SizedBox(height: 16),

              // Revenus Grid
              _buildRevenueGrid(statsAsync),
              const SizedBox(height: 24),

              // Tab Bar for Abonnements vs Historique
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.all(4),
                child: TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  tabAlignment: TabAlignment.center,
                  indicator: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.grey.shade700,
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12),
                  tabs: [
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.card_membership, size: 14),
                          const SizedBox(width: 8),
                          Text('Abonnements (${clientsAsync.value?.length ?? 0})'),
                        ],
                      ),
                    ),
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.receipt_long, size: 14),
                          const SizedBox(width: 8),
                          Text('Historique (${paymentHistoryAsync.value?.length ?? 0})'),
                        ],
                      ),
                    ),
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.description_outlined, size: 14),
                          const SizedBox(width: 8),
                          Text('Factures (${invoicesAsync.value?.length ?? 0})'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Tab contents
              SizedBox(
                height: 520,
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildSubscriptionsTab(clientsAsync),
                    _buildPaymentsTab(paymentHistoryAsync),
                    _buildInvoicesTab(invoicesAsync),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBalanceCard(AsyncValue<PmeStats> statsAsync) {
    return statsAsync.when(
      data: (stats) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.account_balance_wallet_outlined, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Solde PME disponible',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () => setState(() => _isBalanceVisible = !_isBalanceVisible),
                  icon: Icon(
                    _isBalanceVisible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              _isBalanceVisible
                  ? '${_currencyFormat.format(stats.totalBalance)} GNF'
                  : '•••••••••• GNF',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.verified, color: Colors.white, size: 14),
                  const SizedBox(width: 6),
                  Text(
                    '${stats.activeClients} abonnements actifs',
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      loading: () => Container(
        height: 140,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      ),
      error: (err, _) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text('Erreur: $err', style: TextStyle(color: Colors.red.shade700)),
      ),
    );
  }

  Widget _buildRevenueGrid(AsyncValue<PmeStats> statsAsync) {
    final stats = statsAsync.value;
    return Row(
      children: [
        Expanded(
          child: _buildRevenueItem(
            title: 'Aujourd\'hui',
            amount: stats != null ? '${_currencyFormat.format(stats.dailyRevenue)} GNF' : '—',
            icon: Icons.today_outlined,
            color: const Color(0xFF2E7D32),
            bg: const Color(0xFFE8F5E9),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildRevenueItem(
            title: 'Ce mois',
            amount: stats != null ? '${_currencyFormat.format(stats.monthlyRevenue)} GNF' : '—',
            icon: Icons.calendar_month_outlined,
            color: const Color(0xFF1565C0),
            bg: const Color(0xFFE3F2FD),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildRevenueItem(
            title: 'Total cumulé',
            amount: stats != null ? '${_currencyFormat.format(stats.totalRevenue)} GNF' : '—',
            icon: Icons.savings_outlined,
            color: const Color(0xFFE65100),
            bg: const Color(0xFFFFF3E0),
          ),
        ),
      ],
    );
  }

  Widget _buildRevenueItem({
    required String title,
    required String amount,
    required IconData icon,
    required Color color,
    required Color bg,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(height: 8),
          Text(title, style: TextStyle(fontSize: 11, color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _isBalanceVisible ? amount : '••••••',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubscriptionsTab(AsyncValue<List<PmeClient>> clientsAsync) {
    return clientsAsync.when(
      data: (clients) {
        if (clients.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.people_outline, size: 48, color: Colors.grey.shade400),
                const SizedBox(height: 12),
                Text(
                  'Aucun abonnement client pour le moment',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.only(top: 8, bottom: 16),
          itemCount: clients.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final client = clients[index];
            final isAjou = client.paymentStatus == 'A jour';
            final isRetard = client.paymentStatus == 'En retard';
            final badgeBg = isAjou
                ? const Color(0xFFE8F5E9)
                : (isRetard ? const Color(0xFFFFF8E1) : const Color(0xFFFFEBEE));
            final badgeColor = isAjou
                ? const Color(0xFF2E7D32)
                : (isRetard ? const Color(0xFFF57F17) : const Color(0xFFC62828));

            return GestureDetector(
              onTap: () => _showSubscriptionDetail(client),
              child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                        child: Text(
                          client.name.isNotEmpty ? client.name[0].toUpperCase() : 'C',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              client.name,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            if (client.address != null && client.address!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  client.address!,
                                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          client.paymentStatus,
                          style: TextStyle(color: badgeColor, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20, thickness: 0.5),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Tarif mensuel', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                          const SizedBox(height: 2),
                          Text(
                            '${_currencyFormat.format(client.monthlyRate)} GNF / mois',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('Date d\'inscription', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                          const SizedBox(height: 2),
                          Text(
                            _dayFormat.format(client.subscribedAt),
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade700, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                      if (client.phone != null && client.phone!.isNotEmpty)
                        IconButton(
                          tooltip: 'Appeler le client',
                          icon: const Icon(Icons.phone_in_talk, color: AppColors.primary, size: 20),
                          onPressed: () => _makePhoneCall(client.phone!),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      error: (err, _) => Center(child: Text('Erreur: $err')),
    );
  }

  Widget _buildInvoicesTab(AsyncValue<List<PmeInvoice>> invoicesAsync) {
    return invoicesAsync.when(
      data: (invoices) {
        if (invoices.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.description_outlined, size: 48, color: Colors.grey.shade400),
                const SizedBox(height: 12),
                Text(
                  'Aucune facture pour le moment',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.only(top: 8, bottom: 16),
          itemCount: invoices.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final inv = invoices[index];
            final statusLabel = FrenchLabels.status(inv.status);
            final isPaid = statusLabel == 'Payée';

            return GestureDetector(
              onTap: () => _showInvoiceDetail(inv),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isPaid ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isPaid ? Icons.check_rounded : Icons.pending_outlined,
                        color: isPaid ? const Color(0xFF2E7D32) : const Color(0xFFE65100),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            inv.reference.isNotEmpty ? 'Facture ${inv.reference}' : 'Facture',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            inv.citoyenName ?? 'Client',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            inv.issueDate != null
                                ? 'Émise le ${_dayFormat.format(inv.issueDate!)}'
                                : 'Date inconnue',
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          FrenchLabels.formatGnf(inv.amount),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isPaid ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            statusLabel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isPaid ? const Color(0xFF2E7D32) : const Color(0xFFE65100),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      error: (err, _) => Center(child: Text('Erreur: $err')),
    );
  }

  void _showDetailDialog(String title, List<MapEntry<String, String>> rows) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: rows
                .map(
                  (row) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(row.key,
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                        const SizedBox(height: 2),
                        Text(row.value, style: const TextStyle(fontSize: 14)),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  void _showSubscriptionDetail(PmeClient client) {
    _showDetailDialog('Abonnement — ${client.name}', [
      MapEntry('Client', client.name),
      if (client.phone != null && client.phone!.isNotEmpty) MapEntry('Téléphone', client.phone!),
      if (client.email != null && client.email!.isNotEmpty) MapEntry('Email', client.email!),
      if (client.address != null && client.address!.isNotEmpty) MapEntry('Adresse', client.address!),
      MapEntry('Statut de paiement', FrenchLabels.status(client.paymentStatus)),
      MapEntry('Tarif mensuel', FrenchLabels.formatGnf(client.monthlyRate)),
      MapEntry('Inscrit le', _dayFormat.format(client.subscribedAt)),
    ]);
  }

  void _showPaymentDetail(PmePaymentHistoryItem p) {
    _showDetailDialog('Paiement${p.reference != null ? ' — ${p.reference}' : ''}', [
      MapEntry('Client', p.citoyenName ?? 'Paiement abonnement'),
      MapEntry('Montant', FrenchLabels.formatGnf(p.montant)),
      MapEntry('Statut', FrenchLabels.status(p.statut)),
      MapEntry(
          'Date', p.createdAt != null ? _dateFormat.format(p.createdAt!) : 'Date inconnue'),
      if (p.reference != null) MapEntry('Référence', p.reference!),
    ]);
  }

  void _showInvoiceDetail(PmeInvoice inv) {
    _showDetailDialog(
        'Facture${inv.reference.isNotEmpty ? ' — ${inv.reference}' : ''}', [
      MapEntry('Client', inv.citoyenName ?? 'Client'),
      if (inv.citizenPhone != null && inv.citizenPhone!.isNotEmpty)
        MapEntry('Téléphone', inv.citizenPhone!),
      MapEntry('Montant', FrenchLabels.formatGnf(inv.amount)),
      MapEntry('Statut', FrenchLabels.status(inv.status)),
      MapEntry('Émise le',
          inv.issueDate != null ? _dayFormat.format(inv.issueDate!) : 'Date inconnue'),
      MapEntry('Échéance',
          inv.dueDate != null ? _dayFormat.format(inv.dueDate!) : 'Non renseignée'),
      if (inv.paymentMethod != null && inv.paymentMethod!.isNotEmpty)
        MapEntry('Moyen de paiement', switch (inv.paymentMethod) {
          'orange_money' => 'Orange Money',
          'mtn_momo' => 'MTN Mobile Money',
          'cash' => 'Espèces',
          _ => inv.paymentMethod!,
        }),
    ]);
  }

  Widget _buildPaymentsTab(AsyncValue<List<PmePaymentHistoryItem>> paymentsAsync) {
    return paymentsAsync.when(
      data: (payments) {
        if (payments.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.receipt_long_outlined, size: 48, color: Colors.grey.shade400),
                const SizedBox(height: 12),
                Text(
                  'Aucun paiement enregistré',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.only(top: 8, bottom: 16),
          itemCount: payments.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final p = payments[index];
            final isSuccess = p.statut.toLowerCase() == 'completed' || p.statut.toLowerCase() == 'payé';

            return GestureDetector(
              onTap: () => _showPaymentDetail(p),
              child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isSuccess ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isSuccess ? Icons.arrow_downward : Icons.pending_outlined,
                      color: isSuccess ? const Color(0xFF2E7D32) : const Color(0xFFE65100),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.citoyenName ?? 'Paiement abonnement',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          p.createdAt != null ? _dateFormat.format(p.createdAt!) : 'Date inconnue',
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                        ),
                        if (p.reference != null)
                          Text(
                            'Réf: ${p.reference}',
                            style: TextStyle(fontSize: 10, color: Colors.grey.shade400),
                          ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '+${_currencyFormat.format(p.montant)} GNF',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isSuccess ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isSuccess ? 'Validé' : FrenchLabels.status(p.statut),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isSuccess ? const Color(0xFF2E7D32) : const Color(0xFFE65100),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      error: (err, _) => Center(child: Text('Erreur: $err')),
    );
  }
}
