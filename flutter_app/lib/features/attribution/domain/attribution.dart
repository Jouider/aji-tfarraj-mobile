/// D'où vient un spectateur : la source d'une installation (premier contact)
/// ou d'un retour dans l'app par un lien (dernier contact).
///
/// Les noms suivent les UTM de Google (`utm_source`, `utm_medium`,
/// `utm_campaign`, `utm_content`, `utm_term`) : ce sont eux qu'on met dans
/// les liens Instagram et TikTok, eux que Google Play transmet dans le
/// « referrer » d'installation, et eux que Firebase et le panneau lisent.
/// Voir `docs/acquisition.md`.
class Attribution {
  const Attribution({
    required this.source,
    required this.medium,
    this.campaign,
    this.content,
    this.term,
    this.referralToken,
    required this.via,
    required this.capturedAt,
  });

  /// `instagram`, `tiktok`, `cp`, `google-play`, `(direct)`…
  final String source;

  /// `bio`, `story`, `paid`, `referral`, `organic`, `(none)`…
  final String medium;
  final String? campaign;
  final String? content;
  final String? term;

  /// Le jeton du lien d'un chargé public (`/r/{token}`), s'il y en a un.
  final String? referralToken;

  /// Comment on l'a su : `play_referrer` (Android, à l'installation),
  /// `deep_link` (un lien ouvert dans l'app), `branch`, ou `none`.
  final String via;

  final DateTime capturedAt;

  static const viaPlayReferrer = 'play_referrer';
  static const viaDeepLink = 'deep_link';
  static const viaBranch = 'branch';
  static const viaNone = 'none';

  /// Une installation dont on ne sait rien (iOS sans lien, ou Play sans
  /// referrer) : la convention de Google.
  factory Attribution.direct({required String via, DateTime? at}) =>
      Attribution(
        source: '(direct)',
        medium: '(none)',
        via: via,
        capturedAt: at ?? DateTime.now(),
      );

  /// Venu de la fiche Google Play sans lien marqué (recherche dans le
  /// store, page d'accueil de Play…). Play l'écrit lui-même ainsi.
  bool get isPlayOrganic => source == 'google-play' && medium == 'organic';

  bool get isDirect => source == '(direct)';

  /// Lit des paramètres UTM (et `referral_token`). Null quand il n'y a ni
  /// source ni jeton : rien à attribuer.
  ///
  /// Un lien de chargé public sans UTM compte pour `cp / referral`.
  static Attribution? fromParams(
    Map<String, String> p, {
    required String via,
    DateTime? at,
  }) {
    String? v(String k) {
      final x = p[k]?.trim();
      return (x == null || x.isEmpty) ? null : _clean(x);
    }

    // Le jeton garde sa casse : c'est un identifiant, pas un nom de canal.
    final rawToken = p['referral_token']?.trim();
    final token = (rawToken == null || rawToken.isEmpty) ? null : rawToken;
    var source = v('utm_source');
    var medium = v('utm_medium');
    if (source == null && token == null) return null;
    if (token != null) {
      source ??= 'cp';
      medium ??= 'referral';
    }
    return Attribution(
      source: source!,
      medium: medium ?? '(none)',
      campaign: v('utm_campaign'),
      content: v('utm_content'),
      term: v('utm_term'),
      referralToken: token,
      via: via,
      capturedAt: at ?? DateTime.now(),
    );
  }

  /// Le « referrer » d'installation de Google Play, tel que le plugin le
  /// rend : `utm_source=instagram&utm_medium=bio&…`, parfois encodé une ou
  /// deux fois. Toujours une attribution : sans UTM, une installation
  /// directe.
  static Attribution fromPlayReferrer(String raw, {DateTime? at}) =>
      fromParams(parseQueryLike(raw), via: viaPlayReferrer, at: at) ??
      Attribution.direct(via: viaPlayReferrer, at: at);

  /// Un lien ouvert dans l'app (App Link / Universal Link). `/r/{token}` est
  /// un lien de chargé public. Null pour un lien sans UTM ni jeton.
  static Attribution? fromUri(Uri uri, {DateTime? at}) {
    final params = Map<String, String>.from(uri.queryParameters);
    final seg = uri.pathSegments;
    if (seg.length == 2 && seg[0] == 'r' && seg[1].isNotEmpty) {
      params.putIfAbsent('referral_token', () => seg[1]);
    }
    return fromParams(params, via: viaDeepLink, at: at);
  }

  /// Les paramètres d'une session Branch (`~channel`, `~campaign`,
  /// `~feature`, et les UTM ou le jeton ajoutés au lien). Null quand la
  /// session ne vient pas d'un lien Branch.
  static Attribution? fromBranch(Map<dynamic, dynamic> data, {DateTime? at}) {
    if (data['+clicked_branch_link'] != true) return null;
    String? s(String k) {
      final x = data[k];
      return x == null ? null : '$x';
    }

    final p = <String, String>{
      if (s('~channel') != null) 'utm_source': s('~channel')!,
      if (s('~feature') != null) 'utm_medium': s('~feature')!,
      if (s('~campaign') != null) 'utm_campaign': s('~campaign')!,
      for (final k in const [
        'utm_source',
        'utm_medium',
        'utm_campaign',
        'utm_content',
        'utm_term',
        'referral_token',
      ])
        if (s(k) != null) k: s(k)!,
    };
    return fromParams(p, via: viaBranch, at: at) ??
        Attribution(
          source: 'branch',
          medium: '(none)',
          via: viaBranch,
          capturedAt: at ?? DateTime.now(),
        );
  }

  /// `a=1&b=2`, encodé ou non (le referrer de Play arrive souvent encodé :
  /// `utm_source%3Dx%26utm_medium%3Dy`). Les clés en minuscules.
  static Map<String, String> parseQueryLike(String raw) {
    var s = raw.trim();
    // Décoder tant qu'il reste un « = », un « & » ou un « % » encodé (au
    // plus 2 fois : Play encode parfois deux fois).
    for (var i = 0;
        i < 2 && RegExp('%3d|%26|%25', caseSensitive: false).hasMatch(s);
        i++) {
      try {
        s = Uri.decodeComponent(s);
      } catch (_) {
        break;
      }
    }
    if (s.startsWith('?')) s = s.substring(1);
    final out = <String, String>{};
    for (final pair in s.split('&')) {
      final i = pair.indexOf('=');
      if (i <= 0) continue;
      final k = pair.substring(0, i).trim().toLowerCase();
      var v = pair.substring(i + 1).replaceAll('+', ' ');
      try {
        v = Uri.decodeComponent(v);
      } catch (_) {}
      if (k.isNotEmpty) out.putIfAbsent(k, () => v.trim());
    }
    return out;
  }

  /// Une valeur propre : minuscules, sans espaces autour, 100 caractères au
  /// plus. « Instagram » et « instagram » sont le même canal.
  static String _clean(String v) {
    final t = v.trim().toLowerCase();
    return t.length > 100 ? t.substring(0, 100) : t;
  }

  /// La même provenance (pour ne pas renvoyer deux fois la même chose).
  String get signature => [
        source,
        medium,
        campaign,
        content,
        term,
        referralToken,
        via,
      ].map((e) => e ?? '').join('|');

  Map<String, dynamic> toJson() => {
        'source': source,
        'medium': medium,
        if (campaign != null) 'campaign': campaign,
        if (content != null) 'content': content,
        if (term != null) 'term': term,
        if (referralToken != null) 'referral_token': referralToken,
        'via': via,
        'captured_at': capturedAt.toUtc().toIso8601String(),
      };

  static Attribution? fromJson(Object? j) {
    if (j is! Map) return null;
    final source = j['source'];
    final medium = j['medium'];
    final via = j['via'];
    if (source is! String || medium is! String || via is! String) return null;
    return Attribution(
      source: source,
      medium: medium,
      campaign: j['campaign'] as String?,
      content: j['content'] as String?,
      term: j['term'] as String?,
      referralToken: j['referral_token'] as String?,
      via: via,
      capturedAt: DateTime.tryParse('${j['captured_at']}') ?? DateTime.now(),
    );
  }

  @override
  String toString() => 'Attribution($signature)';
}
