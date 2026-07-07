import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/models/pme_models.dart';
import '../../domain/repositories/pme_repository.dart';

class SupabasePmeRepository implements PmeRepository {
  final SupabaseClient _supabase;

  SupabasePmeRepository(this._supabase);

  String? get _userId => _supabase.auth.currentUser?.id;

  @override
  Future<PmeProfile?> getPmeProfile() async {
    final uid = _userId;
    if (uid == null) return null;

    final userRes = await _supabase
        .from('users')
        .select()
        .eq('id', uid)
        .maybeSingle();
    if (userRes == null) return null;

    final infoRes = await _supabase
        .from('pme_info')
        .select()
        .eq('user_id', uid)
        .maybeSingle();

    return PmeProfile.fromJson(userRes, infoRes);
  }

  @override
  Future<List<WasteReport>> getWasteReports() async {
    final uid = _userId;
    if (uid == null) return [];

    final response = await _supabase
        .from('citizen_reports')
        .select('*, users!citizen_reports_citizen_id_fkey(name, phone)')
        .eq('assignedpmeid', uid)
        .order('createdat', ascending: false);

    return (response as List).map((json) => WasteReport.fromJson(json)).toList();
  }

  @override
  Future<List<PmeClient>> getPmeClients() async {
    final uid = _userId;
    if (uid == null) return [];

    final subsRes = await _supabase
        .from('abonnements')
        .select('*, users!abonnements_citoyen_id_fkey(id, name, phone, email, location_address)')
        .eq('pme_id', uid)
        .order('created_at', ascending: false);

    final subs = subsRes as List;
    if (subs.isEmpty) {
      // Fallback legacy
      final legacyRes = await _supabase
          .from('citizen_subscriptions')
          .select('*, users!citizen_subscriptions_citizen_id_fkey(id, name, phone, email, location_address)')
          .eq('pme_id', uid)
          .order('createdat', ascending: false);
      return (legacyRes as List).map((sub) => _clientFromLegacySub(sub)).toList();
    }

    final List<PmeClient> clients = [];
    for (final sub in subs) {
      final citizenId = sub['citoyen_id'];
      List<dynamic> payments = [];
      if (citizenId != null) {
        payments = await _supabase
            .from('paiements')
            .select('created_at, montant, statut')
            .eq('citoyen_id', citizenId)
            .eq('pme_id', uid)
            .eq('statut', 'completed')
            .order('created_at', ascending: false)
            .limit(1);
      }
      clients.add(_clientFromAbonnement(sub, payments));
    }

    return clients;
  }

  PmeClient _clientFromAbonnement(Map<String, dynamic> sub, List<dynamic> payments) {
    final user = sub['users'] as Map<String, dynamic>? ?? {};
    final paymentStatus = _derivePaymentStatus(payments);

    return PmeClient(
      id: sub['citoyen_id'] ?? '',
      name: user['name'] ?? 'Inconnu',
      phone: user['phone'],
      email: user['email'],
      address: user['location_address'],
      subscriptionStatus: sub['statut'] ?? 'active',
      paymentStatus: paymentStatus.status,
      monthlyRate: (sub['montant'] as num?)?.toDouble() ?? 30000,
      lastPaymentDate: paymentStatus.lastDate,
      subscribedAt: sub['created_at'] != null
          ? DateTime.parse(sub['created_at'])
          : DateTime.now(),
    );
  }

  PmeClient _clientFromLegacySub(Map<String, dynamic> sub) {
    final user = sub['users'] as Map<String, dynamic>? ?? {};
    return PmeClient(
      id: sub['citizen_id'] ?? '',
      name: user['name'] ?? 'Inconnu',
      phone: user['phone'],
      email: user['email'],
      address: user['location_address'],
      subscriptionStatus: sub['status'] ?? 'active',
      paymentStatus: 'Non payé',
      monthlyRate: 30000,
      subscribedAt: sub['createdat'] != null
          ? DateTime.parse(sub['createdat'])
          : DateTime.now(),
    );
  }

  ({String status, DateTime? lastDate}) _derivePaymentStatus(List<dynamic> payments) {
    if (payments.isEmpty) return (status: 'Non payé', lastDate: null);

    final latest = payments.first as Map<String, dynamic>;
    final lastDate = latest['created_at'] != null
        ? DateTime.tryParse(latest['created_at'] as String)
        : null;

    if (lastDate == null) return (status: 'Non payé', lastDate: null);

    final daysSince = DateTime.now().difference(lastDate).inDays;
    if (daysSince <= 35) return (status: 'A jour', lastDate: lastDate);
    if (daysSince <= 60) return (status: 'En retard', lastDate: lastDate);
    return (status: 'Non payé', lastDate: lastDate);
  }

  @override
  Future<PmeStats> getPmeStats() async {
    final uid = _userId;
    if (uid == null) {
      return const PmeStats(
        activeClients: 0,
        newSubscribersThisMonth: 0,
        expiredSubscriptions: 0,
        dailyRevenue: 0,
        monthlyRevenue: 0,
        totalRevenue: 0,
        totalCollections: 0,
        totalBalance: 0,
      );
    }

    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day).toIso8601String();
    final startOfMonth = DateTime(now.year, now.month, 1).toIso8601String();

    // Abonnés actifs
    final activeSubsRes = await _supabase
        .from('abonnements')
        .select('id')
        .eq('pme_id', uid)
        .eq('statut', 'active');
    final activeClients = (activeSubsRes as List).length;

    // Nouveaux abonnés ce mois
    final newSubsRes = await _supabase
        .from('abonnements')
        .select('id')
        .eq('pme_id', uid)
        .gte('created_at', startOfMonth);
    final newSubscribersThisMonth = (newSubsRes as List).length;

    // Abonnements expirés
    final expiredRes = await _supabase
        .from('abonnements')
        .select('id')
        .eq('pme_id', uid)
        .eq('statut', 'expired');
    final expiredSubscriptions = (expiredRes as List).length;

    // Revenus depuis la table paiements
    final dailyPayments = await _supabase
        .from('paiements')
        .select('montant')
        .eq('pme_id', uid)
        .eq('statut', 'completed')
        .gte('created_at', startOfDay);

    final monthlyPayments = await _supabase
        .from('paiements')
        .select('montant')
        .eq('pme_id', uid)
        .eq('statut', 'completed')
        .gte('created_at', startOfMonth);

    final allPayments = await _supabase
        .from('paiements')
        .select('montant')
        .eq('pme_id', uid)
        .eq('statut', 'completed');

    double sumAmounts(List<dynamic> rows) =>
        rows.fold<double>(0, (s, p) => s + ((p['montant'] as num?)?.toDouble() ?? 0));

    final dailyRevenue = sumAmounts(dailyPayments as List);
    final monthlyRevenue = sumAmounts(monthlyPayments as List);
    final totalRevenue = sumAmounts(allPayments as List);

    // Solde PME depuis pme_info.balance
    final infoRes = await _supabase
        .from('pme_info')
        .select('balance')
        .eq('user_id', uid)
        .maybeSingle();
    final totalBalance = (infoRes?['balance'] as num?)?.toDouble() ?? totalRevenue;

    // Collectes
    final collectionsRes = await _supabase
        .from('citizen_reports')
        .select('id')
        .eq('assignedpmeid', uid);
    final totalCollections = (collectionsRes as List).length;

    return PmeStats(
      activeClients: activeClients,
      newSubscribersThisMonth: newSubscribersThisMonth,
      expiredSubscriptions: expiredSubscriptions,
      dailyRevenue: dailyRevenue,
      monthlyRevenue: monthlyRevenue,
      totalRevenue: totalRevenue,
      totalCollections: totalCollections,
      totalBalance: totalBalance,
    );
  }

  @override
  Future<List<PmePaymentHistoryItem>> getPaymentHistory() async {
    final uid = _userId;
    if (uid == null) return [];

    final response = await _supabase
        .from('paiements')
        .select('*, users!paiements_citoyen_id_fkey(name)')
        .eq('pme_id', uid)
        .order('created_at', ascending: false)
        .limit(50);

    return (response as List)
        .map((json) => PmePaymentHistoryItem.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<PmeNotification>> getNotifications() async {
    final uid = _userId;
    if (uid == null) return [];

    final response = await _supabase
        .from('notifications')
        .select()
        .eq('user_id', uid)
        .order('createdat', ascending: false);

    return (response as List).map((json) => PmeNotification.fromJson(json)).toList();
  }

  @override
  Future<void> logout() async {
    await _supabase.auth.signOut();
  }
}
