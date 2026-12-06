/// Copy for the charge public's ranking (« Classement ») and the history of
/// their money (« Historique »), added on 05/12/2026.
///
/// A contract, so French and Arabic cannot drift apart. Addressed with « tu »,
/// like the rest of the charge public's space.
library;

import 'package:intl/intl.dart' show DateFormat;

// ─────────────────────────────────────────────────────────────────────────────
// Classement
// ─────────────────────────────────────────────────────────────────────────────

abstract class CpRankingCopy {
  const CpRankingCopy();

  String get navLabel;
  String get tabTitle;

  // Période : `month` | `7` | `30` | `all`
  String period(String key);
  String get allShows;
  String get pickShow;

  String get myPlace;
  String get myPlaceMonth;

  /// « 1er », « 2e » / « الأول »…
  String ordinal(int rank);
  String outOf(int total);
  String came(int n);
  String cameShort(int n);

  /// Sous le nombre, sur la carte « Ma place ».
  String cameLabel(int n);
  String newPeople(int n);

  /// Ce qu'il lui manque pour dépasser celui de devant.
  String gapToNext(int gap, String name);
  String get firstPlace;
  String notRanked(int gap);
  String gapToFirst(int gap);

  String get prizeTitle;
  String get listTitle;
  String get you;
  String get empty;
  String get emptyHint;
  String get privacyNote;
  String get seeRanking;

  /// Le classement vide : on y entre en partageant une émission.
  String get shareCta;
  String get loadError;
  String get retry;

  /// Le compte Public Media : ses chiffres ne se montrent qu'aux super admins.
  String get privateTitle;
  String get privateBody;
}

class CpRankingCopyFr extends CpRankingCopy {
  const CpRankingCopyFr();

  @override
  String get navLabel => 'Classement';
  @override
  String get tabTitle => 'Classement';

  @override
  String period(String key) => switch (key) {
        '7' => '7 jours',
        '30' => '30 jours',
        'all' => 'Depuis le début',
        _ => 'Ce mois',
      };
  @override
  String get allShows => 'Toutes les émissions';
  @override
  String get pickShow => 'Choisir une émission';

  @override
  String get myPlace => 'Ma place';
  @override
  String get myPlaceMonth => 'Ma place ce mois-ci';

  @override
  String ordinal(int rank) => rank == 1 ? '1er' : '${rank}e';
  @override
  String outOf(int total) =>
      'sur $total chargé${total > 1 ? 's' : ''} public${total > 1 ? 's' : ''}';
  @override
  String came(int n) =>
      '$n personne${n > 1 ? 's' : ''} venue${n > 1 ? 's' : ''}';
  @override
  String cameShort(int n) => '$n venu${n > 1 ? 's' : ''}';
  @override
  String cameLabel(int n) => n > 1 ? 'personnes venues' : 'personne venue';
  @override
  String newPeople(int n) =>
      'dont $n nouvelle${n > 1 ? 's' : ''} personne${n > 1 ? 's' : ''}';

  @override
  String gapToNext(int gap, String name) =>
      'Encore $gap personne${gap > 1 ? 's' : ''} pour dépasser $name';
  @override
  String get firstPlace => 'Tu es 1er ! Garde ta place 🔥';
  @override
  String notRanked(int gap) =>
      'Fais venir $gap personne${gap > 1 ? 's' : ''} pour entrer au classement';
  @override
  String gapToFirst(int gap) =>
      '$gap de plus pour prendre la 1re place';

  @override
  String get prizeTitle => 'À gagner';
  @override
  String get listTitle => 'Le classement';
  @override
  String get you => 'Toi';
  @override
  String get empty => 'Personne n\'est encore classé';
  @override
  String get emptyHint =>
      'Sois le premier : partage une émission et fais venir ton public.';
  @override
  String get privacyNote =>
      'Seul le nombre de personnes venues est affiché. Ce que chacun gagne reste privé.';
  @override
  String get seeRanking => 'Voir le classement';
  @override
  String get shareCta => 'Partager une émission';
  @override
  String get loadError => 'Le classement n\'a pas pu être chargé.';
  @override
  String get retry => 'Réessayer';
  @override
  String get privateTitle => 'Cet espace est privé';
  @override
  String get privateBody =>
      'Les chiffres de ce compte ne se consultent que dans l\'administration.';
}

class CpRankingCopyAr extends CpRankingCopy {
  const CpRankingCopyAr();

  @override
  String get navLabel => 'الترتيب';
  @override
  String get tabTitle => 'الترتيب';

  @override
  String period(String key) => switch (key) {
        '7' => '7 أيام',
        '30' => '30 يوم',
        'all' => 'من البداية',
        _ => 'هاد الشهر',
      };
  @override
  String get allShows => 'كل البرامج';
  @override
  String get pickShow => 'اختار برنامج';

  @override
  String get myPlace => 'البلاصة ديالي';
  @override
  String get myPlaceMonth => 'البلاصة ديالي هاد الشهر';

  @override
  String ordinal(int rank) => 'رقم $rank';
  @override
  String outOf(int total) => 'من بين $total مكلف بالجمهور';
  @override
  String came(int n) => '$n شخص جا';
  @override
  String cameShort(int n) => '$n جاو';
  @override
  String cameLabel(int n) => 'جاو بفضلك';
  @override
  String newPeople(int n) => 'منهم $n جداد';

  @override
  String gapToNext(int gap, String name) => 'باقي $gap أشخاص باش تفوت $name';
  @override
  String get firstPlace => 'نتا الأول! حافظ على البلاصة ديالك 🔥';
  @override
  String notRanked(int gap) => 'جيب $gap شخص باش تدخل للترتيب';
  @override
  String gapToFirst(int gap) => 'باقي $gap باش توصل للبلاصة الأولى';

  @override
  String get prizeTitle => 'الجائزة';
  @override
  String get listTitle => 'الترتيب';
  @override
  String get you => 'نتا';
  @override
  String get empty => 'حتى واحد ما دخل للترتيب باقي';
  @override
  String get emptyHint => 'كون الأول: شارك برنامج وجيب الجمهور ديالك.';
  @override
  String get privacyNote =>
      'كيبان غير عدد الناس اللي جاو. شحال كيربح كل واحد كيبقى سري.';
  @override
  String get seeRanking => 'شوف الترتيب';
  @override
  String get shareCta => 'شارك برنامج';
  @override
  String get loadError => 'ما قدرناش نجيبو الترتيب.';
  @override
  String get retry => 'عاود المحاولة';
  @override
  String get privateTitle => 'هاد المساحة خاصة';
  @override
  String get privateBody => 'الأرقام ديال هاد الحساب كتشاف غير فالإدارة.';
}

// ─────────────────────────────────────────────────────────────────────────────
// Historique de l'argent
// ─────────────────────────────────────────────────────────────────────────────

abstract class CpHistoryCopy {
  const CpHistoryCopy();

  String get title;
  String get recentTitle;
  String get seeAll;

  // Groupe : `all` | `gain` | `withdrawal` | `correction`
  String group(String key);
  // Période : `month` | `30` | `90` | `all`
  String period(String key);
  String get searchHint;

  String get totalIn;
  String get totalOut;
  String get net;
  String corrections(int n);

  String get empty;
  String get emptyFiltered;
  String get end;
  String get loadError;
  String get retry;

  String get today;
  String get yesterday;
  String day(DateTime d);
  String dateTime(DateTime d);
  String shortDate(DateTime d);

  /// Le titre d'une ligne, selon son genre (`guest`, `taken`…).
  /// [person] : l'invité ; [other] : l'autre chargé public ou membre du staff ;
  /// [label] : le libellé de l'équipe ou le poste du staff.
  String lineTitle(String kind,
      {String? person, String? other, String? label, int? people});

  /// Ce que la ligne veut dire, en une ou deux phrases, pour la fiche.
  String explain(String kind,
      {String? person,
      String? other,
      String? show,
      String? date,
      String? reason,
      int? was,
      int? people,
      bool own = false});

  String get movedBadge;
  String get takenBadge;
  String wasWorth(int amount);
  String visit(int n);

  String get whyTitle;
  String get detailsTitle;
  String get factGuest;
  String get factShow;
  String get factEpisode;
  String get factOther;
  String get factDate;
  String get factNote;
  String get factReason;
  String get askSupport;
}

class CpHistoryCopyFr extends CpHistoryCopy {
  const CpHistoryCopyFr();

  static const _months = [
    'janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août',
    'septembre', 'octobre', 'novembre', 'décembre', //
  ];

  @override
  String get title => 'Historique de mon argent';
  @override
  String get recentTitle => 'Derniers mouvements';
  @override
  String get seeAll => 'Tout l\'historique';

  @override
  String group(String key) => switch (key) {
        'gain' => 'Gains',
        'withdrawal' => 'Retraits',
        'correction' => 'Retenues',
        _ => 'Tout',
      };
  @override
  String period(String key) => switch (key) {
        '30' => '30 jours',
        '90' => '3 mois',
        'all' => 'Toujours',
        _ => 'Ce mois',
      };
  @override
  String get searchHint => 'Chercher un invité, une émission…';

  @override
  String get totalIn => 'Entré';
  @override
  String get totalOut => 'Sorti';
  @override
  String get net => 'Bilan';
  @override
  String corrections(int n) => n == 1
      ? '1 retenue sur cette période : touche-la pour savoir pourquoi.'
      : '$n retenues sur cette période : touche-les pour savoir pourquoi.';

  @override
  String get empty => 'Aucun mouvement pour l\'instant';
  @override
  String get emptyFiltered => 'Rien sur cette période avec ces filtres';
  @override
  String get end => 'C\'est tout pour cette période';
  @override
  String get loadError => 'L\'historique n\'a pas pu être chargé.';
  @override
  String get retry => 'Réessayer';

  @override
  String get today => 'Aujourd\'hui';
  @override
  String get yesterday => 'Hier';
  @override
  String day(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';
  @override
  String dateTime(DateTime d) =>
      '${day(d)} à ${DateFormat('HH:mm').format(d)}';
  @override
  String shortDate(DateTime d) => DateFormat('dd/MM/yyyy').format(d);

  String _de(String name) =>
      RegExp(r'^[aeiouâàéèêëîïôûüh]', caseSensitive: false).hasMatch(name)
          ? "d'$name"
          : 'de $name';

  @override
  String lineTitle(String kind,
      {String? person, String? other, String? label, int? people}) {
    final who = person ?? 'Un invité';
    return switch (kind) {
      'guest' => '$who est venu',
      'returned' => '$who, ton public, rendu',
      'swap_in' =>
        other != null ? 'Le soir ${_de(other)} te revient' : 'Un soir te revient',
      'walk_in' => '$who, venu sur place',
      'own_visit' => 'Ta venue au tournage',
      'staff_pay' => label != null ? 'Paie : $label' : 'Paie du staff',
      'transfer_in' => other != null ? 'Reçu ${_de(other)}' : 'Transfert reçu',
      'credit' => label?.isNotEmpty == true ? label! : 'Ajouté par l\'équipe',
      'payment' => 'Retrait',
      'taken' => other != null
          ? '$who est le public ${_de(other)}'
          : '$who est le public d\'un autre',
      'duplicate' => 'Doublon de compte : $who',
      'swap_out' => other != null
          ? 'Soir passé à $other'
          : 'Soir passé à un autre chargé public',
      'left' => '$who est parti avant la fin',
      'transfer_out' => other != null ? 'Envoyé à $other' : 'Transfert envoyé',
      'debit' => label?.isNotEmpty == true ? label! : 'Retenue de l\'équipe',
      _ => 'Mouvement',
    };
  }

  @override
  String explain(String kind,
      {String? person,
      String? other,
      String? show,
      String? date,
      String? reason,
      int? was,
      int? people,
      bool own = false}) {
    final who = person ?? 'Cette personne';
    final at = [
      if (show != null) show,
      if (date != null) 'le $date',
    ].join(' ');
    final atShow = at.isEmpty ? '' : ' à $at';
    return switch (kind) {
      'guest' => '$who est venu$atShow grâce à toi. Ce passage est payé.',
      'returned' => reason == 'duplicate'
          ? '$who avait aussi un autre compte, inscrit avec toi en premier. L\'équipe a regroupé les deux : l\'argent te revient.'
          : '$who est venu$atShow avec ${other ?? 'un autre chargé public'}, mais c\'est ton public depuis le début : le premier chargé public qui l\'a fait venir garde son public. L\'argent te revient.',
      'swap_in' =>
        '${other ?? 'Le chargé public de ces personnes'} n\'a pas travaillé à ce tournage$atShow. Ces personnes sont venues grâce à toi ce soir-là : l\'argent te revient.',
      'walk_in' =>
        '$who est venu$atShow sans réservation, avec toi. L\'équipe l\'a noté à l\'entrée.',
      'own_visit' => 'Tu es venu toi-même au tournage$atShow.',
      'staff_pay' => 'Ta paie pour ce poste$atShow.',
      'transfer_in' =>
        '${other ?? 'Un membre du staff'} t\'a transféré cet argent.',
      'credit' =>
        'L\'équipe a ajouté ce gain à la main (une feuille de présence, un oubli…).',
      'payment' =>
        'Cet argent t\'a été payé (Wafacash, espèces…). Il sort de ton solde.',
      'taken' =>
        '$who est venu$atShow avec toi, mais était déjà le public ${other != null ? _de(other) : 'd\'un autre chargé public'} avant. La règle : le premier chargé public qui fait venir quelqu\'un garde son public. L\'équipe a donc rendu l\'argent de ce soir à ${other ?? 'son chargé public'}. Ton gain reste dans l\'historique, juste au-dessus de cette retenue.',
      'duplicate' =>
        '$who avait un autre compte, inscrit d\'abord avec ${other ?? 'un autre chargé public'}. L\'équipe a regroupé les deux comptes : ${people != null && people > 1 ? 'ces $people passages reviennent' : 'ce passage revient'} au premier chargé public.',
      'swap_out' =>
        'Tu n\'as pas travaillé à ce tournage$atShow. L\'argent de ce soir passe à ${other ?? 'celui'} qui a fait venir ces personnes ce soir-là. Ton public reste le tien pour les prochains tournages.',
      'left' => own
          ? 'Tu es parti avant la fin du tournage$atShow : ce passage n\'est pas payé.'
          : '$who a quitté le tournage$atShow avant la fin : ce passage n\'est pas payé${was != null ? ' (il aurait rapporté $was DH)' : ''}.',
      'transfer_out' =>
        'Tu as transféré cet argent à ${other ?? 'un membre du staff'}.',
      'debit' => 'L\'équipe a retiré ce montant de ton solde.',
      _ => '',
    };
  }

  @override
  String get movedBadge => 'Repris ensuite';
  @override
  String get takenBadge => 'Retenue';
  @override
  String wasWorth(int amount) => 'Aurait rapporté $amount DH';
  @override
  String visit(int n) => n == 1 ? '1re venue' : '${n}e venue';

  @override
  String get whyTitle => 'Pourquoi ?';
  @override
  String get detailsTitle => 'Détails';
  @override
  String get factGuest => 'Personne';
  @override
  String get factShow => 'Émission';
  @override
  String get factEpisode => 'Tournage du';
  @override
  String get factOther => 'Avec';
  @override
  String get factDate => 'Noté le';
  @override
  String get factNote => 'Note';
  @override
  String get factReason => 'Raison notée';
  @override
  String get askSupport => 'Une question ? Écris-nous';
}

class CpHistoryCopyAr extends CpHistoryCopy {
  const CpHistoryCopyAr();

  static const _months = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'ماي', 'يونيو', 'يوليوز', 'غشت',
    'شتنبر', 'أكتوبر', 'نونبر', 'دجنبر', //
  ];

  @override
  String get title => 'تاريخ الفلوس ديالي';
  @override
  String get recentTitle => 'آخر الحركات';
  @override
  String get seeAll => 'كل التاريخ';

  @override
  String group(String key) => switch (key) {
        'gain' => 'الأرباح',
        'withdrawal' => 'السحوبات',
        'correction' => 'الاقتطاعات',
        _ => 'الكل',
      };
  @override
  String period(String key) => switch (key) {
        '30' => '30 يوم',
        '90' => '3 شهور',
        'all' => 'من البداية',
        _ => 'هاد الشهر',
      };
  @override
  String get searchHint => 'قلب على مدعو ولا برنامج…';

  @override
  String get totalIn => 'دخل';
  @override
  String get totalOut => 'خرج';
  @override
  String get net => 'الحصيلة';
  @override
  String corrections(int n) => n == 1
      ? 'اقتطاع واحد فهاد المدة: ضغط عليه باش تعرف علاش.'
      : '$n اقتطاعات فهاد المدة: ضغط عليهم باش تعرف علاش.';

  @override
  String get empty => 'حتى حركة باقي';
  @override
  String get emptyFiltered => 'والو فهاد المدة بهاد الفلاتر';
  @override
  String get end => 'هادشي كلشي فهاد المدة';
  @override
  String get loadError => 'ما قدرناش نجيبو التاريخ.';
  @override
  String get retry => 'عاود المحاولة';

  @override
  String get today => 'اليوم';
  @override
  String get yesterday => 'البارح';
  @override
  String day(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';
  @override
  String dateTime(DateTime d) =>
      '${day(d)} على ${DateFormat('HH:mm').format(d)}';
  @override
  String shortDate(DateTime d) => DateFormat('dd/MM/yyyy').format(d);

  @override
  String lineTitle(String kind,
      {String? person, String? other, String? label, int? people}) {
    final who = person ?? 'مدعو';
    return switch (kind) {
      'guest' => '$who جا',
      'returned' => '$who، الجمهور ديالك، رجع ليك',
      'swap_in' => other != null ? 'النهار ديال $other رجع ليك' : 'نهار رجع ليك',
      'walk_in' => '$who، جا بلا حجز',
      'own_visit' => 'الحضور ديالك للتصوير',
      'staff_pay' => label != null ? 'الخلصة: $label' : 'خلصة الستاف',
      'transfer_in' => other != null ? 'توصلتي من $other' : 'تحويل توصلتي بيه',
      'credit' => label?.isNotEmpty == true ? label! : 'زادو الفريق',
      'payment' => 'سحب',
      'taken' => other != null
          ? '$who من الجمهور ديال $other'
          : '$who من جمهور مكلف آخر',
      'duplicate' => 'حساب مكرر: $who',
      'swap_out' => other != null ? 'النهار مشى لـ $other' : 'النهار مشى لمكلف آخر',
      'left' => '$who خرج قبل النهاية',
      'transfer_out' => other != null ? 'صيفطتي لـ $other' : 'تحويل صيفطتيه',
      'debit' => label?.isNotEmpty == true ? label! : 'اقتطاع من الفريق',
      _ => 'حركة',
    };
  }

  @override
  String explain(String kind,
      {String? person,
      String? other,
      String? show,
      String? date,
      String? reason,
      int? was,
      int? people,
      bool own = false}) {
    final who = person ?? 'هاد الشخص';
    final at = [
      if (show != null) show,
      if (date != null) 'نهار $date',
    ].join(' ');
    final atShow = at.isEmpty ? '' : ' لـ $at';
    return switch (kind) {
      'guest' => '$who جا$atShow بفضلك. هاد الحضور مخلص.',
      'returned' => reason == 'duplicate'
          ? '$who كان عندو حساب آخر، مسجل معاك نتا الأول. الفريق جمع الحسابين: الفلوس رجعات ليك.'
          : '$who جا$atShow مع ${other ?? 'مكلف آخر'}، ولكن هو من الجمهور ديالك من الأول: أول مكلف جابو كيبقى الجمهور ديالو. الفلوس رجعات ليك.',
      'swap_in' =>
        '${other ?? 'المكلف ديال هاد الناس'} ما خدمش فهاد التصوير$atShow. هاد الناس جاو بفضلك داك النهار: الفلوس ليك.',
      'walk_in' => '$who جا$atShow بلا حجز، معاك. الفريق سجلو فالباب.',
      'own_visit' => 'جيتي نتا بنفسك للتصوير$atShow.',
      'staff_pay' => 'الخلصة ديالك على هاد المهمة$atShow.',
      'transfer_in' => '${other ?? 'واحد من الستاف'} حول ليك هاد الفلوس.',
      'credit' => 'الفريق زاد هاد الربح بيدو (ورقة الحضور، شي نسيان…).',
      'payment' => 'هاد الفلوس تخلصتي بيها (وفاكاش، كاش…). كتخرج من الرصيد ديالك.',
      'taken' =>
        '$who جا$atShow معاك، ولكن كان ديجا من الجمهور ديال ${other ?? 'مكلف آخر'} من قبل. القاعدة: أول مكلف كيجيب شي واحد كيبقى الجمهور ديالو. داكشي علاش الفريق رجع الفلوس ديال داك النهار لـ ${other ?? 'المكلف ديالو'}. الربح ديالك باقي فالتاريخ، فوق هاد الاقتطاع.',
      'duplicate' =>
        '$who كان عندو حساب آخر، مسجل الأول مع ${other ?? 'مكلف آخر'}. الفريق جمع الحسابين: ${people != null && people > 1 ? 'هاد $people حضورات رجعو' : 'هاد الحضور رجع'} لأول مكلف.',
      'swap_out' =>
        'ما خدمتيش فهاد التصوير$atShow. الفلوس ديال داك النهار مشات لـ ${other ?? 'اللي'} جاب هاد الناس داك النهار. الجمهور ديالك باقي ديالك للتصويرات الجاية.',
      'left' => own
          ? 'خرجتي قبل نهاية التصوير$atShow: هاد الحضور ما تخلصش.'
          : '$who خرج من التصوير$atShow قبل النهاية: هاد الحضور ما تخلصش${was != null ? ' (كان غادي يجيب $was درهم)' : ''}.',
      'transfer_out' => 'حولتي هاد الفلوس لـ ${other ?? 'واحد من الستاف'}.',
      'debit' => 'الفريق نقص هاد المبلغ من الرصيد ديالك.',
      _ => '',
    };
  }

  @override
  String get movedBadge => 'ترجع من بعد';
  @override
  String get takenBadge => 'اقتطاع';
  @override
  String wasWorth(int amount) => 'كان غادي يجيب $amount درهم';
  @override
  String visit(int n) => 'الحضور رقم $n';

  @override
  String get whyTitle => 'علاش؟';
  @override
  String get detailsTitle => 'التفاصيل';
  @override
  String get factGuest => 'الشخص';
  @override
  String get factShow => 'البرنامج';
  @override
  String get factEpisode => 'التصوير ديال';
  @override
  String get factOther => 'مع';
  @override
  String get factDate => 'تسجل نهار';
  @override
  String get factNote => 'ملاحظة';
  @override
  String get factReason => 'السبب';
  @override
  String get askSupport => 'عندك سؤال؟ كتب لينا';
}
