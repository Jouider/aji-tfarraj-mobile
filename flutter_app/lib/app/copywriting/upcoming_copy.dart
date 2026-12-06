/// « Prochaines émissions » : les tournages à venir, toutes émissions
/// confondues, et l'alerte quand une place se libère sur un plateau complet.
///
/// Un contrat, pour que le français et l'arabe ne divergent pas.
abstract class UpcomingCopy {
  /// Le titre de la section de l'accueil et de l'écran.
  String get title;

  /// Sous le titre de l'écran.
  String get subtitle;

  String get today;
  String get tomorrow;

  /// « 12 places », « Plus que 4 places », « Complet ».
  String seatsLeft(int n);
  String lastSeats(int n);
  String get full;

  /// Le jour même, sur la carte de l'accueil : « Dans 2 h », « Dans 35 min ».
  String startsIn(int minutes);

  /// Le bouton sur un tournage complet, et son état une fois activé.
  String get alertMe;
  String get alertOn;

  /// Après un toucher.
  String get alertOnToast;
  String get alertOffToast;

  /// Un serveur qui ne connaît pas encore l'alerte (404).
  String get alertUnavailable;

  /// Personne n'est encore connecté : l'alerte suit le compte.
  String get alertNeedsLogin;

  /// Aucun tournage daté à venir.
  String get emptyTitle;
  String get emptyBody;
}

class UpcomingCopyFr implements UpcomingCopy {
  const UpcomingCopyFr();

  @override
  String get title => 'Prochaines émissions';
  @override
  String get subtitle =>
      'Tous les tournages à venir, du plus proche au plus lointain.';
  @override
  String get today => 'Aujourd\'hui';
  @override
  String get tomorrow => 'Demain';
  @override
  String seatsLeft(int n) => n == 1 ? '1 place' : '$n places';
  @override
  String lastSeats(int n) => n == 1 ? 'Plus qu\'1 place' : 'Plus que $n places';
  @override
  String get full => 'Complet';
  @override
  String startsIn(int minutes) {
    if (minutes < 60) return 'Dans ${minutes < 1 ? 1 : minutes} min';
    return 'Dans ${minutes ~/ 60} h';
  }

  @override
  String get alertMe => 'M\'alerter';
  @override
  String get alertOn => 'Alerte activée';
  @override
  String get alertOnToast =>
      'C\'est noté : on te prévient dès qu\'une place se libère.';
  @override
  String get alertOffToast => 'Alerte retirée.';
  @override
  String get alertUnavailable =>
      'L\'alerte arrive bientôt. Reviens voir dans quelques jours.';
  @override
  String get alertNeedsLogin => 'Connecte-toi pour recevoir l\'alerte.';
  @override
  String get emptyTitle => 'Aucun tournage annoncé';
  @override
  String get emptyBody =>
      'Les prochaines dates arrivent bientôt. Active les notifications pour '
      'les voir en premier.';
}

class UpcomingCopyAr implements UpcomingCopy {
  const UpcomingCopyAr();

  @override
  String get title => 'البرامج الجاية';
  @override
  String get subtitle => 'كاع التصويرات الجاية، من الأقرب للأبعد.';
  @override
  String get today => 'اليوم';
  @override
  String get tomorrow => 'غدا';
  @override
  String seatsLeft(int n) => n == 1 ? 'بلاصة وحدة' : '$n بلايص';
  @override
  String lastSeats(int n) =>
      n == 1 ? 'بقات غير بلاصة وحدة' : 'بقاو غير $n بلايص';
  @override
  String get full => 'عامر';
  @override
  String startsIn(int minutes) {
    if (minutes < 60) {
      final m = minutes < 1 ? 1 : minutes;
      return 'بعد $m دقيقة';
    }
    final h = minutes ~/ 60;
    if (h == 1) return 'بعد ساعة';
    if (h == 2) return 'بعد ساعتين';
    return 'بعد $h سوايع';
  }

  @override
  String get alertMe => 'نبّهني';
  @override
  String get alertOn => 'التنبيه مفعّل';
  @override
  String get alertOnToast => 'تسجّلات: غادي نعلموك ملي تتحرر شي بلاصة.';
  @override
  String get alertOffToast => 'تحيّد التنبيه.';
  @override
  String get alertUnavailable => 'التنبيه جاي قريب. رجع شوف من بعد شي أيام.';
  @override
  String get alertNeedsLogin => 'دخل لحسابك باش يوصلك التنبيه.';
  @override
  String get emptyTitle => 'حتى تصوير ما تعلن';
  @override
  String get emptyBody =>
      'التواريخ الجاية قريبة. شعّل الإشعارات باش تشوفها هو الأول.';
}
