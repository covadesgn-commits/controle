import '../models/pme_models.dart';

abstract class PmeRepository {
  Future<PmeProfile?> getPmeProfile();

  /// Met à jour le profil de la PME connectée (PUT /api/pme/profile).
  /// Seuls les champs renseignés sont envoyés. Renvoie le profil à jour.
  Future<PmeProfile?> updatePmeProfile({
    String? name,
    String? email,
    String? businessName,
    String? licenseNumber,
    String? ifu,
    String? rccm,
    String? locationAddress,
    String? locationQuartier,
    String? locationCommune,
  });

  Future<List<WasteReport>> getWasteReports();
  Future<List<PmeClient>> getPmeClients();
  Future<List<PmeCollector>> getCollectors();
  Future<PmeStats> getPmeStats();
  Future<List<PmePaymentHistoryItem>> getPaymentHistory();
  Future<List<PmeInvoice>> getInvoices();
  Future<List<PmeNotification>> getNotifications();
  Future<void> updateReportStatus(String reportId, String status, {String? notes});
  Future<void> logout();
}
