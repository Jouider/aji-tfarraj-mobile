/// La carte « Ma fidélité » de l'accueil : les points et le niveau, visibles
/// à chaque ouverture, pas seulement au fond du profil.
abstract class LoyaltyHomeCopy {
  String get title;

  /// « 1 250 points ».
  String points(String formatted, int n);

  /// Sous les points, quand le serveur n'envoie pas de niveau.
  String get earnHint;

  /// Pour les lecteurs d'écran : la carte entière ouvre la fidélité.
  String get openHint;

  /// En haut de l'écran Fidélité, au-dessus du solde.
  String get myPoints;

  /// Le mot sous le nombre : « points », « point ».
  String pointsUnit(int n);

  /// Le titre au-dessus de la roue et des vidéos.
  String get earnMoreTitle;
}

class LoyaltyHomeCopyFr implements LoyaltyHomeCopy {
  const LoyaltyHomeCopyFr();

  @override
  String get title => 'Ma fidélité';
  @override
  String points(String formatted, int n) =>
      n == 1 ? '$formatted point' : '$formatted points';
  @override
  String get earnHint => 'Des points à chaque tournage où tu viens.';
  @override
  String get openHint => 'Voir mes points et mes récompenses';
  @override
  String get myPoints => 'Mes points';
  @override
  String pointsUnit(int n) => n == 1 || n == -1 ? 'point' : 'points';
  @override
  String get earnMoreTitle => 'Gagne plus de points';
}

class LoyaltyHomeCopyAr implements LoyaltyHomeCopy {
  const LoyaltyHomeCopyAr();

  @override
  String get title => 'الوفاء ديالي';
  @override
  String points(String formatted, int n) => '$formatted نقطة';
  @override
  String get earnHint => 'نقط فكل تصوير كتحضر فيه.';
  @override
  String get openHint => 'شوف النقط والهدايا ديالي';
  @override
  String get myPoints => 'النقط ديالي';
  @override
  String pointsUnit(int n) => 'نقطة';
  @override
  String get earnMoreTitle => 'جمع نقط كثر';
}
