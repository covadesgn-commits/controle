/// Constantes métier pour les abonnements citoyens → PME.
class SubscriptionConstants {
  static const double monthlyAmountGnf = 30000;
  static const String currency = 'GNF';
  static const int subscriptionDurationDays = 30;

  static const String alreadySubscribedMessage =
      'Vous êtes déjà abonné à une PME. Veuillez résilier votre abonnement actuel avant d\'en choisir une autre.';

  static const String subscriptionDisclaimer =
      'En poursuivant, vous souscrivez à un abonnement mensuel de collecte de déchets auprès de cette PME.';
}
