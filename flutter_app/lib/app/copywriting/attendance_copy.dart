/// Copy for « Je viens / Je ne viens plus » the day before, for a seat offered
/// from the waiting list, for the shuttle, and for reliability (presence
/// bonus, reduced priority after absences).
///
/// A contract, so French and Arabic cannot drift apart. Addressed with
/// « vous », like « Ma réservation ».
abstract class AttendanceCopy {
  // ── A confirmed seat, the day before ──────────────────────────────────────

  /// The question, with when it is: « Demain à 20:00 » or « Aujourd'hui à… »
  /// (null: no date known).
  String askTitle(String? when);
  String get askBody;
  String get yes;
  String get no;

  /// Once they said yes.
  String confirmedTitle(String? when);
  String get confirmedBody;
  String get confirmedDone;

  /// Before the day before: when they will be asked.
  String get opensLater;

  // ── A seat offered from the waiting list ──────────────────────────────────
  String get offeredTitle;
  String get offeredBody;

  /// On the day, without an offer: they can still say they can come.
  String get dayOfTitle;
  String get dayOfBody;
  String get offeredDone;

  // ── Why « Je viens » did not go through ───────────────────────────────────
  String get errorNotOpen;
  String get errorStarted;
  String get errorNotConfirmable;
  String get errorGeneric;

  // ── When ──────────────────────────────────────────────────────────────────
  String today(String time);
  String tomorrow(String time);
  String onDay(String date, String time);

  // ── The shuttle ───────────────────────────────────────────────────────────
  String get shuttleTitle;
  String pickupAt(String time, String point);
  String pickupFrom(String point);
  String returnTo(String point);

  // ── Reliability ───────────────────────────────────────────────────────────
  String get reducedTitle;
  String reducedBody(int absences);
  String presenceBonus(int points);
  String absencesSoFar(int absences, int limit);

  /// The line in the points history.
  String get presenceBonusHistory;
}

class AttendanceCopyFr implements AttendanceCopy {
  const AttendanceCopyFr();

  @override
  String askTitle(String? when) =>
      when == null ? 'Vous venez toujours ?' : '$when : vous venez toujours ?';
  @override
  String get askBody =>
      'Dites-le-nous : si vous ne venez plus, votre place ira tout de suite '
      'à quelqu\'un de la liste d\'attente.';
  @override
  String get yes => 'Je viens';
  @override
  String get no => 'Je ne viens plus';

  @override
  String confirmedTitle(String? when) =>
      when == null ? 'Présence confirmée' : 'Présence confirmée · $when';
  @override
  String get confirmedBody =>
      'Merci ! N\'oubliez pas votre CIN et votre billet. Un empêchement de '
      'dernière minute ? Libérez votre place ici.';
  @override
  String get confirmedDone => 'C\'est noté : à très vite !';

  @override
  String get opensLater =>
      'La veille du tournage, on vous demandera de confirmer votre venue.';

  @override
  String get offeredTitle => 'Une place s\'est libérée !';
  @override
  String get offeredBody =>
      'Vous pouvez venir ? Répondez « Je viens » : l\'équipe confirme votre '
      'place et votre billet arrive ici.';
  @override
  String get dayOfTitle => 'C\'est aujourd\'hui';
  @override
  String get dayOfBody =>
      'Si une place se libère, vous pouvez venir ? Répondez « Je viens » : '
      'l\'équipe vous la donne en priorité.';
  @override
  String get offeredDone =>
      'C\'est noté ! L\'équipe confirme votre place au plus vite.';

  @override
  String get errorNotOpen =>
      'La confirmation ouvre la veille du tournage. Revenez demain !';
  @override
  String get errorStarted => 'Le tournage a déjà commencé.';
  @override
  String get errorNotConfirmable =>
      'Cette réservation ne peut plus être confirmée.';
  @override
  String get errorGeneric =>
      'Impossible de confirmer pour le moment. Vérifiez votre connexion et '
      'réessayez.';

  @override
  String today(String time) => 'Aujourd\'hui à $time';
  @override
  String tomorrow(String time) => 'Demain à $time';
  @override
  String onDay(String date, String time) => 'Le $date à $time';

  @override
  String get shuttleTitle => 'Navette';
  @override
  String pickupAt(String time, String point) => 'Départ à $time · $point';
  @override
  String pickupFrom(String point) => 'Départ : $point';
  @override
  String returnTo(String point) => 'Retour : $point';

  @override
  String get reducedTitle => 'Priorité réduite';
  @override
  String reducedBody(int absences) =>
      'Vous n\'êtes pas venu(e) à vos $absences derniers tournages confirmés : '
      'vos prochaines demandes passent après les autres. Venez au prochain '
      'pour retrouver votre priorité — et si vous ne pouvez pas venir, '
      'libérez votre place dans l\'app.';
  @override
  String presenceBonus(int points) => '+$points points bonus à chaque présence';
  @override
  String absencesSoFar(int absences, int limit) => absences <= 1
      ? '$absences absence sur $limit avant la priorité réduite'
      : '$absences absences sur $limit avant la priorité réduite';

  @override
  String get presenceBonusHistory => 'Bonus présence';
}

class AttendanceCopyAr implements AttendanceCopy {
  const AttendanceCopyAr();

  @override
  String askTitle(String? when) =>
      when == null ? 'هل ستحضر؟' : '$when: هل ستحضر؟';
  @override
  String get askBody =>
      'أخبرنا: إن لم تعد قادراً على الحضور، سيذهب مكانك فوراً إلى شخص من '
      'لائحة الانتظار.';
  @override
  String get yes => 'سأحضر';
  @override
  String get no => 'لن أحضر';

  @override
  String confirmedTitle(String? when) =>
      when == null ? 'تم تأكيد حضورك' : 'تم تأكيد حضورك · $when';
  @override
  String get confirmedBody =>
      'شكراً! لا تنسَ بطاقتك الوطنية وتذكرتك. طرأ لك ظرف في آخر لحظة؟ '
      'حرّر مكانك من هنا.';
  @override
  String get confirmedDone => 'تم التسجيل: نراك قريباً!';

  @override
  String get opensLater => 'في اليوم السابق للتصوير، سنطلب منك تأكيد حضورك.';

  @override
  String get offeredTitle => 'تحرّر مكان!';
  @override
  String get offeredBody =>
      'هل يمكنك الحضور؟ أجب « سأحضر »: سيؤكد الفريق مكانك وتصلك تذكرتك هنا.';
  @override
  String get dayOfTitle => 'التصوير اليوم';
  @override
  String get dayOfBody =>
      'إن تحرّر مكان، هل يمكنك الحضور؟ أجب « سأحضر »: سيمنحك الفريق إياه '
      'بالأولوية.';
  @override
  String get offeredDone => 'تم التسجيل! سيؤكد الفريق مكانك في أقرب وقت.';

  @override
  String get errorNotOpen => 'يُفتح التأكيد في اليوم السابق للتصوير. عُد غداً!';
  @override
  String get errorStarted => 'لقد بدأ التصوير.';
  @override
  String get errorNotConfirmable => 'لم يعد بالإمكان تأكيد هذا الحجز.';
  @override
  String get errorGeneric =>
      'تعذّر التأكيد حالياً. تحقق من اتصالك وأعد المحاولة.';

  @override
  String today(String time) => 'اليوم على الساعة $time';
  @override
  String tomorrow(String time) => 'غداً على الساعة $time';
  @override
  String onDay(String date, String time) => 'يوم $date على الساعة $time';

  @override
  String get shuttleTitle => 'الحافلة';
  @override
  String pickupAt(String time, String point) => 'الانطلاق على $time · $point';
  @override
  String pickupFrom(String point) => 'الانطلاق: $point';
  @override
  String returnTo(String point) => 'العودة: $point';

  @override
  String get reducedTitle => 'أولوية منخفضة';
  @override
  String reducedBody(int absences) =>
      'لم تحضر آخر $absences تصويرات مؤكدة: ستأتي طلباتك القادمة بعد طلبات '
      'الآخرين. احضر التصوير القادم لتستعيد أولويتك، وإن لم تستطع الحضور '
      'فحرّر مكانك من التطبيق.';
  @override
  String presenceBonus(int points) => '+$points نقطة إضافية عن كل حضور';
  @override
  String absencesSoFar(int absences, int limit) =>
      'غياب $absences من $limit قبل خفض الأولوية';

  @override
  String get presenceBonusHistory => 'مكافأة الحضور';
}
