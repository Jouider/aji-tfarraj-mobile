/// Copy for a reservation that cannot go through, shown BEFORE the tap: on the
/// show's « Réserver » bar, on each episode, and on the booking screen.
///
/// Each block says what is wrong in a title, why in a sentence, and what to do
/// in the button — or nothing to press when nothing can be done. A contract,
/// so French and Arabic cannot drift apart. Addressed with « vous », like the
/// rest of the audience's space.
abstract class ReserveBlockCopy {
  // ── A request already exists for this episode ────────────────────────────
  String get alreadyReservedTitle;
  String get alreadyReservedBody;
  String get alreadyReservedCta;

  /// On an episode card, in place of « Réserver ».
  String get alreadyReservedChip;

  /// When the server says so without naming the reservation.
  String get seeMyReservations;

  // ── Refused by the team for this episode ──────────────────────────────────
  String get rejectedTitle;
  String get rejectedBody;
  String get rejectedCta;
  String get rejectedChip;

  // ── Closed: inactive, already recorded, or gone ───────────────────────────
  String get unavailableTitle;
  String get unavailableBody;

  // ── Full ──────────────────────────────────────────────────────────────────
  String get soldOutTitle;
  String get soldOutBody;

  // ── Under 18 ──────────────────────────────────────────────────────────────
  String get ageTitle;
  String get ageBody;
  String get ageChip;

  // ── Already confirmed on another show that day ────────────────────────────
  String get sameDayTitle;
  String sameDayBody(String? otherShow);
  String get sameDayCta;
  String get sameDayChip;

  // ── Profile incomplete ────────────────────────────────────────────────────
  String get profileTitle;

  /// [missing] are labels from the getters below, already deduplicated.
  String profileBody(List<String> missing);
  String get profileCta;

  String get fieldPhoto;
  String get fieldPhone;
  String get fieldPhoneVerified;
  String get fieldBirthday;
  String get fieldGender;
  String get fieldName;
  String get fieldCity;
}

/// The labels of the profile fields the server lists as missing, in its order,
/// one per thing to fill: `first_name` and `last_name` are one « nom ». Fields
/// the app does not know are left out rather than shown raw.
List<String> missingProfileLabels(ReserveBlockCopy c, List<String> fields) {
  final labels = <String>[];
  for (final field in fields) {
    final label = switch (field) {
      'avatar' || 'avatar_url' || 'live_photo_captured_at' => c.fieldPhoto,
      'phone_country_code' || 'phone_number' => c.fieldPhone,
      'phone_verified_at' => c.fieldPhoneVerified,
      'birthday' => c.fieldBirthday,
      'gender' => c.fieldGender,
      'first_name' || 'last_name' => c.fieldName,
      'city_name' || 'district' || 'city' => c.fieldCity,
      _ => null,
    };
    if (label != null && !labels.contains(label)) labels.add(label);
  }
  return labels;
}

class ReserveBlockCopyFr implements ReserveBlockCopy {
  const ReserveBlockCopyFr();

  @override
  String get alreadyReservedTitle => 'Vous avez déjà réservé cet épisode';
  @override
  String get alreadyReservedBody =>
      'Votre demande est enregistrée : suivez-la dans « Ma réservation ».';
  @override
  String get alreadyReservedCta => 'Voir ma réservation';
  @override
  String get alreadyReservedChip => 'Réservé';
  @override
  String get seeMyReservations => 'Voir mes réservations';

  @override
  String get rejectedTitle => 'Demande refusée pour cet épisode';
  @override
  String get rejectedBody =>
      'L\'équipe n\'a pas retenu votre demande pour cet épisode : elle ne '
      'peut pas être refaite. Choisissez un autre épisode.';
  @override
  String get rejectedCta => 'Demande refusée';
  @override
  String get rejectedChip => 'Refusé';

  @override
  String get unavailableTitle => 'Réservations fermées';
  @override
  String get unavailableBody =>
      'Cet épisode n\'est plus ouvert à la réservation.';

  @override
  String get soldOutTitle => 'Complet';
  @override
  String get soldOutBody => 'Toutes les places de cet épisode sont prises.';

  @override
  String get ageTitle => 'Réservé aux 18 ans et plus';
  @override
  String get ageBody =>
      'D\'après la date de naissance de votre profil, vous n\'avez pas encore '
      '18 ans. Les tournages sont réservés aux personnes majeures.';
  @override
  String get ageChip => '18 ans +';

  @override
  String get sameDayTitle => 'Vous avez déjà une émission ce jour-là';
  @override
  String sameDayBody(String? otherShow) =>
      '${otherShow != null ? 'Votre place est confirmée pour « $otherShow » ' : 'Votre place est confirmée sur une autre émission '}'
      'le même jour. Une seule émission par jour : libérez cette place pour '
      'demander celle-ci.';
  @override
  String get sameDayCta => 'Voir mon autre réservation';
  @override
  String get sameDayChip => 'Même jour';

  @override
  String get profileTitle => 'Complétez votre profil pour réserver';
  @override
  String profileBody(List<String> missing) => missing.isEmpty
      ? 'Il manque quelques informations à votre profil.'
      : 'Il manque : ${missing.join(', ')}.';
  @override
  String get profileCta => 'Compléter mon profil';

  @override
  String get fieldPhoto => 'votre photo';
  @override
  String get fieldPhone => 'votre téléphone';
  @override
  String get fieldPhoneVerified => 'la vérification du téléphone';
  @override
  String get fieldBirthday => 'votre date de naissance';
  @override
  String get fieldGender => 'votre genre';
  @override
  String get fieldName => 'vos nom et prénom';
  @override
  String get fieldCity => 'votre ville et quartier';
}

class ReserveBlockCopyAr implements ReserveBlockCopy {
  const ReserveBlockCopyAr();

  @override
  String get alreadyReservedTitle => 'لقد حجزت هذه الحلقة من قبل';
  @override
  String get alreadyReservedBody => 'طلبك مسجّل: تابعه في «حجزي».';
  @override
  String get alreadyReservedCta => 'عرض حجزي';
  @override
  String get alreadyReservedChip => 'محجوز';
  @override
  String get seeMyReservations => 'عرض حجوزاتي';

  @override
  String get rejectedTitle => 'تم رفض طلبك لهذه الحلقة';
  @override
  String get rejectedBody =>
      'لم يقبل الفريق طلبك لهذه الحلقة، ولا يمكن تقديمه من جديد. اختر حلقة '
      'أخرى.';
  @override
  String get rejectedCta => 'الطلب مرفوض';
  @override
  String get rejectedChip => 'مرفوض';

  @override
  String get unavailableTitle => 'الحجز مغلق';
  @override
  String get unavailableBody => 'لم تعد هذه الحلقة متاحة للحجز.';

  @override
  String get soldOutTitle => 'مكتمل';
  @override
  String get soldOutBody => 'كل أماكن هذه الحلقة محجوزة.';

  @override
  String get ageTitle => 'مخصص لمن بلغوا 18 سنة فما فوق';
  @override
  String get ageBody =>
      'حسب تاريخ الميلاد في ملفك الشخصي، لم تبلغ 18 سنة بعد. التصوير مخصص '
      'للراشدين فقط.';
  @override
  String get ageChip => '+18';

  @override
  String get sameDayTitle => 'لديك برنامج آخر في نفس اليوم';
  @override
  String sameDayBody(String? otherShow) =>
      '${otherShow != null ? 'مكانك مؤكد في «$otherShow» ' : 'مكانك مؤكد في برنامج آخر '}'
      'في نفس اليوم. برنامج واحد فقط في اليوم: حرّر ذلك المكان لتطلب هذا.';
  @override
  String get sameDayCta => 'عرض حجزي الآخر';
  @override
  String get sameDayChip => 'نفس اليوم';

  @override
  String get profileTitle => 'أكمل ملفك الشخصي للحجز';
  @override
  String profileBody(List<String> missing) => missing.isEmpty
      ? 'تنقص بعض المعلومات في ملفك الشخصي.'
      : 'ينقص: ${missing.join('، ')}.';
  @override
  String get profileCta => 'إكمال الملف الشخصي';

  @override
  String get fieldPhoto => 'صورتك';
  @override
  String get fieldPhone => 'رقم هاتفك';
  @override
  String get fieldPhoneVerified => 'تأكيد رقم الهاتف';
  @override
  String get fieldBirthday => 'تاريخ ميلادك';
  @override
  String get fieldGender => 'الجنس';
  @override
  String get fieldName => 'اسمك الكامل';
  @override
  String get fieldCity => 'مدينتك وحيّك';
}
