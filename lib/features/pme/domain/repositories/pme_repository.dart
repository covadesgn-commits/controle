import '../models/pme_models.dart';

abstract class PmeRepository {
  Future<PmeProfile?> getPmeProfile();
  Future<List<WasteReport>> getWasteReports();
  Future<List<PmeClient>> getPmeClients();
  Future<PmeStats> getPmeStats();
  Future<List<PmePaymentHistoryItem>> getPaymentHistory();
  Future<List<PmeNotification>> getNotifications();
  Future<List<PmePrestation>> getPrestations();
  Future<void> updateReportStatus(String reportId, String status, {String? notes});
  Future<void> updatePrestationStatus(String prestationId, String status, {String? reason});
  Future<PmeProfile?> updatePmeProfile(Map<String, dynamic> data);
  Future<void> logout();
}
