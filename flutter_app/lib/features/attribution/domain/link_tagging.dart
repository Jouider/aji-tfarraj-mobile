/// Ajoute des UTM à un lien partagé, sans écraser ceux qu'il porte déjà (le
/// serveur peut en mettre). Un lien qui ne se lit pas est rendu tel quel.
///
/// Les liens de parrainage partent marqués : la page `/r/{token}` du serveur
/// les recopie dans le referrer de Google Play, et l'installation arrive
/// attribuée au bon canal. Voir `docs/acquisition.md`.
String tagLink(
  String url, {
  required String source,
  required String medium,
  String? campaign,
  String? content,
}) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || !(uri.scheme == 'https' || uri.scheme == 'http')) {
    return url;
  }
  final params = Map<String, String>.from(uri.queryParameters);
  void put(String k, String? v) {
    if (v != null && v.isNotEmpty) params.putIfAbsent(k, () => v);
  }

  put('utm_source', source);
  put('utm_medium', medium);
  put('utm_campaign', campaign);
  put('utm_content', content);
  return uri.replace(queryParameters: params).toString();
}

/// Le lien d'un chargé public ou d'un membre qui invite pour une émission.
///
/// `cp / referral` pour un chargé public, `member / share` pour un membre ;
/// la campagne est l'émission (`show-12`), le contenu l'épisode quand il y
/// en a un (`ep-34`).
String tagReferralShareLink(
  String url, {
  required bool isChargePublic,
  required int showId,
  int? episodeId,
}) =>
    tagLink(
      url,
      source: isChargePublic ? 'cp' : 'member',
      medium: isChargePublic ? 'referral' : 'share',
      campaign: 'show-$showId',
      content: episodeId == null ? null : 'ep-$episodeId',
    );
