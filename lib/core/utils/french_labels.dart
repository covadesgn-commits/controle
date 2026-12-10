import 'package:intl/intl.dart';

/// Libellés français et formatages d'affichage partagés.
///
/// Correctif V2 (blocages 9/10/11/14 + libellés) : les écrans affichaient
/// des enums bruts (`RÉCUPÉRÉ_USINE`, `cancelled`, `expired`,
/// `tri_effectué`, `livrée_ztt`), des montants non formatés (`125000.0 GNF`)
/// et des textes encodés (`%20`). Toute valeur brute venue de l'API doit
/// passer par ces helpers avant affichage.
class FrenchLabels {
  static final NumberFormat _gnfFormat = NumberFormat('#,###', 'fr_FR');

  /// `125000` / `125000.0` -> `125 000 GNF`.
  static String formatGnf(num? amount) {
    if (amount == null) return '0 GNF';
    return '${_gnfFormat.format(amount)} GNF';
  }

  /// Décode les séquences `%20` (et autres `%XX`) restées dans les textes
  /// stockés côté API. Ne lève jamais : retourne le texte tel quel en cas
  /// d'échec.
  static String decode(String? text) {
    if (text == null || text.isEmpty) return '';
    if (!text.contains('%')) return text;
    try {
      return Uri.decodeFull(text);
    } catch (_) {
      return text;
    }
  }

  /// Libellé français d'un statut brut (signalement, commande, abonnement,
  /// paiement, facture, tri). La comparaison est insensible à la casse et
  /// aux espaces/underscores. Toute valeur inconnue est retournée telle
  /// quelle (décodée), jamais vide.
  static String status(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '—';
    final key = raw.trim().toLowerCase().replaceAll(' ', '_');
    switch (key) {
      // Signalements
      case 'reçu':
      case 'recu':
        return 'Reçu';
      case 'acceptée':
      case 'acceptee':
      case 'accepté':
      case 'accepte':
        return 'Accepté';
      case 'en_route':
        return 'En route';
      case 'collectée':
      case 'collectee':
        return 'Collecté';
      case 'livrée_ztt':
      case 'livree_ztt':
        return 'Livré au ZTT';
      case 'tri_effectué':
      case 'tri_effectue':
        return 'Tri effectué';
      case 'disponible_matière':
      case 'disponible_matiere':
        return 'Matière disponible';
      case 'récupéré_usine':
      case 'recupere_usine':
      case 'récupéré':
      case 'recupere':
        return 'Récupéré par l\u2019usine';
      case 'rejetée':
      case 'rejetee':
        return 'Rejeté';
      case 'annulée':
      case 'annulee':
      case 'annulé':
        return 'Annulé';
      // Commandes marketplace
      case 'confirmed':
        return 'Confirmée';
      case 'processing':
        return 'En préparation';
      case 'shipped':
        return 'En livraison';
      case 'delivered':
        return 'Livrée';
      case 'cancelled':
        return 'Annulée';
      // Abonnements / paiements / factures
      case 'active':
        return 'Actif';
      case 'expired':
        return 'Expiré';
      case 'pending':
        return 'En attente';
      case 'completed':
      case 'payée':
      case 'payee':
      case 'paid':
        return 'Payée';
      case 'approved':
      case 'validé':
      case 'valide':
        return 'Validé';
      case 'rejected':
        return 'Rejeté';
      case 'failed':
        return 'Échoué';
      default:
        return decode(raw.trim());
    }
  }

  /// Badge ZTT : une entrée dont le tri est terminé n'est plus « En attente ».
  static String zttEntryStatus(bool sortingCompleted) {
    return sortingCompleted ? 'Trié' : 'En attente';
  }

  /// Texte de notification : remplace les enums bruts restés dans les
  /// messages générés côté serveur (« …est désormais : livrée_ztt ») par
  /// leur libellé français, et décode les `%20`. Ne touche pas au reste
  /// du message.
  static String notificationText(String? text) {
    if (text == null || text.isEmpty) return '';
    var out = decode(text);
    const replacements = {
      'RÉCUPÉRÉ_USINE': 'Récupéré par l\u2019usine',
      'récupéré_usine': 'Récupéré par l\u2019usine',
      'livrée_ztt': 'Livré au ZTT',
      'tri_effectué': 'Tri effectué',
      'disponible_matière': 'Matière disponible',
      'en_route': 'En route',
      'collectée': 'Collecté',
      'acceptée': 'Accepté',
      'rejetée': 'Rejeté',
      'annulée': 'Annulé',
    };
    replacements.forEach((raw, label) {
      out = out.replaceAll(raw, label);
    });
    return out;
  }
}
