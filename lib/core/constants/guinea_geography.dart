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
}
