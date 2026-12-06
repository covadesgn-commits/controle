/// Répertoire géographique officiel des Villes et Communes de Guinée
/// Utilisé pour la sélection en cascade (Ville → Commune) dans CoVaDeS.
class GuineaGeography {
  static const Map<String, List<String>> citiesAndCommunes = {
    'Conakry': [
      'Kaloum',
      'Dixinn',
      'Matam',
      'Matoto',
      'Ratoma',
      'Kassa',
      'Gbessia',
      'Tombolia',
      'Lambanyi',
      'Sonfonia',
      'Kagbelen',
      'Sanoyah',
    ],
    'Kindia': [
      'Kindia Centre',
      'Coyah',
      'Dubréka',
      'Forécariah',
      'Télimélé',
    ],
    'Boké': [
      'Boké Centre',
      'Boffa',
      'Fria',
      'Gaoual',
      'Koundara',
    ],
    'Mamou': [
      'Mamou Centre',
      'Dalaba',
      'Pita',
    ],
    'Labé': [
      'Labé Centre',
      'Koubia',
      'Lélouma',
      'Mali',
      'Tougué',
    ],
    'Faranah': [
      'Faranah Centre',
      'Dabola',
      'Dinguiraye',
      'Kissidougou',
    ],
    'Kankan': [
      'Kankan Centre',
      'Kérouané',
      'Kouroussa',
      'Mandiana',
      'Siguiri',
    ],
    'Nzérékoré': [
      'Nzérékoré Centre',
      'Beyla',
      'Guéckédou',
      'Lola',
      'Macenta',
      'Yomou',
    ],
  };

  static List<String> get cities => citiesAndCommunes.keys.toList();

  static List<String> getCommunesForCity(String city) {
    return citiesAndCommunes[city] ?? [];
  }

  /// Ville et commune par defaut du pilote CoVaDeS (Labe).
  /// La ville ne doit jamais retomber sur Conakry pour un usager du pilote :
  /// le modele `User.location` ne stocke pas la ville, donc tout
  /// `?? 'Conakry'` est un defaut mensonger. La ville se deduit de la
  /// commune avec [cityForCommune] ci-dessous.
  static const String defaultCity = 'Labé';
  static const String defaultCommune = 'Labé Centre';

  /// Centre de la zone d'exploitation du pilote (Labe Centre).
  static const double pilotLatitude = 11.3167;
  static const double pilotLongitude = -12.2833;

  /// Ville d'une commune (recherche inverse), ou null si inconnue.
  static String? cityForCommune(String? commune) {
    if (commune == null || commune.isEmpty) return null;
    final wanted = commune.trim().toLowerCase();
    for (final entry in citiesAndCommunes.entries) {
      for (final c in entry.value) {
        if (c.toLowerCase() == wanted) return entry.key;
      }
    }
    return null;
  }

  /// Ville d'une commune, ou la ville du pilote si la commune est inconnue.
  static String cityForCommuneOrDefault(String? commune) {
    return cityForCommune(commune) ?? defaultCity;
  }

  /// Lieux proposes pour le tri ZTT : communes de Labe + Hafia (quartier pilote).
  static List<String> get labeSortingPlaces {
    final communes = List<String>.from(getCommunesForCity(defaultCity));
    if (!communes.contains('Hafia')) communes.insert(1, 'Hafia');
    return communes;
  }

  /// Vrai si les coordonnees sont en Guinee. Garde-fou contre un GPS
  /// d'emulateur ou une position aberrante : ne jamais centrer une carte
  /// ni enregistrer un signalement hors Guinee.
  static bool isInGuinea(double latitude, double longitude) {
    return latitude >= 7.0 &&
        latitude <= 13.0 &&
        longitude >= -14.0 &&
        longitude <= -7.0;
  }

  /// Vrai si les coordonnees sont proches du centre du pilote (rayon ~55 km).
  /// Sert a filtrer les marqueurs aberrants ([0, 0], longitude erronee)
  /// avant d'ajuster la vue d'une carte.
  static bool isNearPilotCenter(double latitude, double longitude) {
    return (latitude - pilotLatitude).abs() < 0.5 &&
        (longitude - pilotLongitude).abs() < 0.5;
  }
}
