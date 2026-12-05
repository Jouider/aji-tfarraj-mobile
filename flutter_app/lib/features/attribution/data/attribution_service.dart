import 'dart:convert';

import 'package:android_play_install_referrer/android_play_install_referrer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aji_tfarraj/app/analytics/analytics_service.dart';
import 'package:aji_tfarraj/app/auth/token_storage.dart' show authStateProvider;
import 'package:aji_tfarraj/app/network/api_client.dart';
import 'package:aji_tfarraj/features/attribution/domain/attribution.dart';
import 'package:aji_tfarraj/features/campaigns/data/campaigns_repository.dart'
    show campaignCallerProvider;
import 'package:aji_tfarraj/features/notifications/data/notification_repository.dart'
    show sharedPreferencesProvider;

/// Le premier contact : d'où vient l'installation. Écrit une seule fois.
const kFirstTouchKey = 'attribution_first_touch';

/// Le dernier lien marqué ouvert dans l'app (retour par une story, un lien
/// de chargé public…). Remplacé à chaque lien.
const kLastTouchKey = 'attribution_last_touch';

/// Le referrer de Play a été lu (ou il n'y en a pas : iOS).
const kInstallCheckedKey = 'attribution_install_checked';

/// Ce que le serveur a déjà reçu : on ne renvoie que ce qui a changé.
const kSentSignatureKey = 'attribution_sent_signature';

/// Lit le referrer d'installation de Google Play. Remplacé en test.
typedef InstallReferrerReader = Future<String?> Function();

/// Envoie la provenance au serveur. Remplacé en test.
typedef AttributionSender = Future<void> Function(Map<String, dynamic> body);

Future<String?> readPlayInstallReferrer() async {
  if (defaultTargetPlatform != TargetPlatform.android) return null;
  final details = await AndroidPlayInstallReferrer.installReferrer;
  return details.installReferrer ?? '';
}

/// Mesurer l'acquisition : d'où vient chaque spectateur.
///
/// 1. **À l'installation** (Android) : le referrer de Google Play, qui porte
///    les UTM du lien qui a mené au store (Instagram, TikTok, chargé
///    public…). Lu une fois. iOS n'en a pas : l'installation y est
///    « (direct) » sauf si un lien l'a précédée.
/// 2. **À chaque lien** ouvert dans l'app : ses UTM (dernier contact, et
///    premier contact s'il n'y en avait pas).
/// 3. **Firebase** : propriétés utilisateur `acq_source`, `acq_medium`,
///    `acq_campaign` (premier contact) et un événement `acquisition` par
///    contact.
/// 4. **Le serveur** : `POST /api/me/attribution` dès qu'une personne est
///    connectée, puis à chaque changement. C'est là qu'on relie un canal à
///    des inscriptions, des réservations et des présences — donc à un coût
///    par spectateur.
///
/// Tout est silencieux : une attribution ratée ne bloque jamais l'app.
class AttributionService {
  AttributionService(
    this._ref, {
    InstallReferrerReader? readReferrer,
    AttributionSender? send,
    DateTime Function()? clock,
  })  : _readReferrer = readReferrer ?? readPlayInstallReferrer,
        _send = send,
        _now = clock ?? DateTime.now;

  final Ref _ref;
  final InstallReferrerReader _readReferrer;
  final AttributionSender? _send;
  final DateTime Function() _now;

  SharedPreferences get _prefs => _ref.read(sharedPreferencesProvider);

  Attribution? get firstTouch => _read(kFirstTouchKey);
  Attribution? get lastTouch => _read(kLastTouchKey);

  Attribution? _read(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      return Attribution.fromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  Future<void> _write(String key, Attribution a) =>
      _prefs.setString(key, jsonEncode(a.toJson()));

  /// Au premier lancement : le referrer de Play (Android). Une erreur de
  /// lecture laisse la porte ouverte au lancement suivant.
  Future<void> captureInstall() async {
    if (_prefs.getBool(kInstallCheckedKey) == true) return;
    String? raw;
    try {
      raw = await _readReferrer();
    } catch (e) {
      if (kDebugMode) debugPrint('[Attribution] referrer: $e');
      return; // on réessaiera
    }
    if (firstTouch == null) {
      final a = raw == null
          ? Attribution.direct(via: Attribution.viaNone, at: _now())
          : Attribution.fromPlayReferrer(raw, at: _now());
      await _write(kFirstTouchKey, a);
      await _reportToAnalytics(a, firstTouch: true);
    }
    await _prefs.setBool(kInstallCheckedKey, true);
    await sendIfNeeded();
  }

  /// Un lien ouvert dans l'app (App Link, Universal Link, session Branch).
  /// Sans UTM ni jeton, rien.
  Future<void> recordTouch(Attribution? a) async {
    if (a == null) return;
    await _write(kLastTouchKey, a);
    final first = firstTouch;
    // Un lien qui précède la lecture du referrer, ou une installation
    // « (direct) » sur iOS ouverte par un lien : c'est lui, le premier
    // contact.
    final isFirst = first == null ||
        (first.isDirect &&
            _now().difference(first.capturedAt) < const Duration(hours: 1));
    if (isFirst) await _write(kFirstTouchKey, a);
    await _reportToAnalytics(a, firstTouch: isFirst);
    await sendIfNeeded();
  }

  Future<void> recordUri(Uri uri) =>
      recordTouch(Attribution.fromUri(uri, at: _now()));

  Future<void> _reportToAnalytics(Attribution a,
      {required bool firstTouch}) async {
    final analytics = _ref.read(analyticsServiceProvider);
    await analytics.logAcquisition(
      source: a.source,
      medium: a.medium,
      campaign: a.campaign,
      content: a.content,
      via: a.via,
      firstTouch: firstTouch,
    );
    if (firstTouch) {
      await analytics.setAcquisitionProperties(
        source: a.source,
        medium: a.medium,
        campaign: a.campaign,
      );
    }
  }

  /// La charge utile de `POST /api/me/attribution`.
  Future<Map<String, dynamic>?> payload() async {
    final first = firstTouch;
    if (first == null) return null;
    final caller = await _ref.read(campaignCallerProvider)();
    return {
      'first_touch': first.toJson(),
      if (lastTouch != null) 'last_touch': lastTouch!.toJson(),
      'install_id': caller.deviceId,
      'platform': caller.platform,
      'app_version': caller.appVersion,
    };
  }

  /// Déconnecté : le prochain compte connecté recevra la provenance.
  Future<void> forgetSent() => _prefs.remove(kSentSignatureKey);

  /// Envoie au serveur, une fois connecté, ce qu'il n'a pas encore reçu.
  /// Un serveur qui ne connaît pas encore la route (404) : on réessaie au
  /// prochain lancement.
  Future<void> sendIfNeeded() async {
    final token = _ref.read(authStateProvider).valueOrNull;
    if (token == null || token.isEmpty) return;
    final first = firstTouch;
    if (first == null) return;
    final signature = '${first.signature}#${lastTouch?.signature ?? ''}';
    if (_prefs.getString(kSentSignatureKey) == signature) return;
    try {
      final body = await payload();
      if (body == null) return;
      await (_send ??
          (b) => _ref
              .read(apiClientProvider)
              .post<dynamic>('/api/me/attribution', data: b))(body);
      await _prefs.setString(kSentSignatureKey, signature);
    } catch (e) {
      if (kDebugMode) debugPrint('[Attribution] send: $e');
    }
  }
}

final attributionServiceProvider =
    Provider<AttributionService>((ref) => AttributionService(ref));
