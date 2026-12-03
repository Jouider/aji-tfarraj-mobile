/// Copy for « Ma réservation » and for giving a place back: a pending request
/// withdrawn, or a confirmed seat freed by someone who can no longer come.
///
/// A contract, so French and Arabic cannot drift apart: a string added here and
/// missing in one language does not compile. Addressed with « vous », like the
/// rest of the audience's space.
abstract class ReservationCopy {
  // ── A confirmed seat, given back ──────────────────────────────────────────

  /// The action, on the ticket and on the reservation.
  String get cantCome;

  /// On the reservation, next to the action: why it is worth saying.
  String get cantComeTitle;
  String get cantComeBody;

  /// The confirmation.
  String get freeSeatTitle;
  String get freeSeatBody;
  String get freeSeatKeep;
  String get freeSeatConfirm;
  String get freeSeatDone;

  // ── A pending request, withdrawn ──────────────────────────────────────────
  String get cancelRequest;
  String get cancelRequestTitle;
  String get cancelRequestBody;
  String get cancelRequestKeep;
  String get cancelRequestDone;

  // ── Why it did not go through ─────────────────────────────────────────────
  String get errorStarted;
  String get errorNotCancellable;
  String get errorGeneric;

  // ── « Ma réservation » ────────────────────────────────────────────────────
  String get factDate;
  String get factTime;
  String get factPlace;
  String get factChannel;
  String get directions;
  String get number;
  String get seats;
  String get bookedOn;
  String expiresOn(String when);

  /// How far away the recording is, on the poster.
  String get today;
  String get tomorrow;
  String inDays(int days);

  /// Request sent, confirmed by the team, ticket ready: always three.
  List<String> get steps;
  String get discoverShows;
}

class ReservationCopyFr implements ReservationCopy {
  const ReservationCopyFr();

  @override
  String get cantCome => 'Je ne peux plus venir';
  @override
  String get cantComeTitle => 'Un empêchement ?';
  @override
  String get cantComeBody =>
      'Prévenez-nous : votre place ira à quelqu\'un de la liste d\'attente.';

  @override
  String get freeSeatTitle => 'Libérer votre place ?';
  @override
  String get freeSeatBody =>
      'Votre billet ne sera plus valide et votre place sera proposée à '
      'quelqu\'un de la liste d\'attente. Merci de nous prévenir !';
  @override
  String get freeSeatKeep => 'Garder ma place';
  @override
  String get freeSeatConfirm => 'Libérer ma place';
  @override
  String get freeSeatDone => 'Place libérée. Merci de nous avoir prévenus !';

  @override
  String get cancelRequest => 'Annuler ma demande';
  @override
  String get cancelRequestTitle => 'Annuler votre demande ?';
  @override
  String get cancelRequestBody =>
      'Votre demande sera retirée. Vous pourrez en faire une nouvelle tant '
      'qu\'il reste des places.';
  @override
  String get cancelRequestKeep => 'Garder ma demande';
  @override
  String get cancelRequestDone => 'Demande annulée';

  @override
  String get errorStarted =>
      'Le tournage a déjà commencé : la place ne peut plus être libérée.';
  @override
  String get errorNotCancellable =>
      'Cette réservation ne peut plus être annulée.';
  @override
  String get errorGeneric =>
      'Impossible d\'annuler pour le moment. Vérifiez votre connexion et '
      'réessayez.';

  @override
  String get factDate => 'Date';
  @override
  String get factTime => 'Heure';
  @override
  String get factPlace => 'Lieu';
  @override
  String get factChannel => 'Chaîne';
  @override
  String get directions => 'Itinéraire';
  @override
  String get number => 'N° de réservation';
  @override
  String get seats => 'Places';
  @override
  String get bookedOn => 'Réservée le';
  @override
  String expiresOn(String when) => 'Expire le $when';

  @override
  String get today => 'Aujourd\'hui';
  @override
  String get tomorrow => 'Demain';
  @override
  String inDays(int days) => 'Dans $days jours';

  @override
  List<String> get steps => const ['Demande', 'Confirmée', 'Billet'];
  @override
  String get discoverShows => 'Découvrir les émissions';
}

class ReservationCopyAr implements ReservationCopy {
  const ReservationCopyAr();

  @override
  String get cantCome => 'لن أتمكن من الحضور';
  @override
  String get cantComeTitle => 'طرأ لك ظرف؟';
  @override
  String get cantComeBody => 'أخبرنا: سيذهب مكانك إلى شخص من لائحة الانتظار.';

  @override
  String get freeSeatTitle => 'هل تريد التخلي عن مكانك؟';
  @override
  String get freeSeatBody =>
      'لن تبقى تذكرتك صالحة، وسيُقترح مكانك على شخص من لائحة الانتظار. '
      'شكراً لإخبارنا!';
  @override
  String get freeSeatKeep => 'الاحتفاظ بمكاني';
  @override
  String get freeSeatConfirm => 'التخلي عن مكاني';
  @override
  String get freeSeatDone => 'تم تحرير مكانك. شكراً لإخبارنا!';

  @override
  String get cancelRequest => 'إلغاء طلبي';
  @override
  String get cancelRequestTitle => 'هل تريد إلغاء طلبك؟';
  @override
  String get cancelRequestBody =>
      'سيتم سحب طلبك. يمكنك تقديم طلب جديد ما دامت هناك أماكن متاحة.';
  @override
  String get cancelRequestKeep => 'الاحتفاظ بطلبي';
  @override
  String get cancelRequestDone => 'تم إلغاء الطلب';

  @override
  String get errorStarted => 'لقد بدأ التصوير: لم يعد بالإمكان تحرير المكان.';
  @override
  String get errorNotCancellable => 'لم يعد بالإمكان إلغاء هذا الحجز.';
  @override
  String get errorGeneric =>
      'تعذّر الإلغاء حالياً. تحقق من اتصالك وأعد المحاولة.';

  @override
  String get factDate => 'التاريخ';
  @override
  String get factTime => 'الساعة';
  @override
  String get factPlace => 'المكان';
  @override
  String get factChannel => 'القناة';
  @override
  String get directions => 'الاتجاهات';
  @override
  String get number => 'رقم الحجز';
  @override
  String get seats => 'المقاعد';
  @override
  String get bookedOn => 'تاريخ الحجز';
  @override
  String expiresOn(String when) => 'ينتهي في $when';

  @override
  String get today => 'اليوم';
  @override
  String get tomorrow => 'غداً';
  @override
  String inDays(int days) => switch (days) {
        2 => 'بعد يومين',
        <= 10 => 'بعد $days أيام',
        _ => 'بعد $days يوماً',
      };

  @override
  List<String> get steps => const ['الطلب', 'التأكيد', 'التذكرة'];
  @override
  String get discoverShows => 'اكتشف البرامج';
}
