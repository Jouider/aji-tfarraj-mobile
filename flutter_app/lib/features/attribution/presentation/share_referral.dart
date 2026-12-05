import 'dart:ui' show Rect;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:aji_tfarraj/app/analytics/analytics_service.dart';
import 'package:aji_tfarraj/features/attribution/domain/link_tagging.dart';
import 'package:aji_tfarraj/features/auth/data/auth_repository.dart';

/// Le nom de l'app choisie dans la feuille de partage, quand le téléphone le
/// dit : sur Android le paquet (`com.whatsapp`), sur iOS le type d'activité.
/// `share_sheet` sinon.
String shareMethodFrom(ShareResult r) {
  if (r.status != ShareResultStatus.success) return 'share_sheet';
  final raw = r.raw.trim();
  if (raw.isEmpty) return 'share_sheet';
  return raw.length > 100 ? raw.substring(0, 100) : raw;
}

/// Partage un lien de parrainage **marqué** (UTM : qui partage, pour quelle
/// émission) et compte le partage dans Firebase (`share`).
///
/// [message] reçoit le lien marqué et rend le texte du partage.
Future<ShareResult> shareReferralLink(
  WidgetRef ref, {
  required String link,
  required String Function(String taggedLink) message,
  required int showId,
  int? episodeId,
  Rect? origin,
}) async {
  final user = ref.read(loginAuthStateProvider).user;
  final isCp = user?.canUseChargePublicMode ?? false;
  final tagged = tagReferralShareLink(
    link,
    isChargePublic: isCp,
    showId: showId,
    episodeId: episodeId,
  );
  final result = await Share.share(
    message(tagged),
    sharePositionOrigin: origin,
  );
  if (result.status != ShareResultStatus.dismissed) {
    ref.read(analyticsServiceProvider).logShare(
          contentType: isCp ? 'cp_link' : 'member_link',
          itemId: episodeId != null ? 'ep-$episodeId' : 'show-$showId',
          method: shareMethodFrom(result),
        );
  }
  return result;
}
