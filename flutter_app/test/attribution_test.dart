// Mesurer l'acquisition : d'où vient chaque spectateur.
//
// Ce qui doit tenir : le referrer de Play se lit encodé ou non ; un lien de
// chargé public sans UTM compte pour « cp / referral » et garde la casse de
// son jeton ; le premier contact n'est écrit qu'une fois ; le serveur reçoit
// la provenance une fois connecté, puis seulement quand elle change ; les
// liens partagés partent marqués sans écraser ce qu'ils portent.

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aji_tfarraj/app/auth/token_storage.dart';
import 'package:aji_tfarraj/features/attribution/data/attribution_service.dart';
import 'package:aji_tfarraj/features/attribution/domain/attribution.dart';
import 'package:aji_tfarraj/features/attribution/domain/link_tagging.dart';
import 'package:aji_tfarraj/features/auth/data/auth_repository.dart'
    show isFreshAccount;
import 'package:aji_tfarraj/features/campaigns/data/campaigns_repository.dart';
import 'package:aji_tfarraj/features/notifications/data/notification_repository.dart'
    show sharedPreferencesProvider;

final _t = DateTime.utc(2026, 12, 5, 10);

class _FakeAuth extends AuthStateNotifier {
  _FakeAuth(this.token);
  final String? token;
  @override
  Future<String?> build() async => token;
}

void main() {
  group('lire une provenance', () {
    test('le referrer de Play, en clair', () {
      final a = Attribution.fromPlayReferrer(
          'utm_source=Instagram&utm_medium=bio&utm_campaign=hiver-2026',
          at: _t);
      expect(a.source, 'instagram');
      expect(a.medium, 'bio');
      expect(a.campaign, 'hiver-2026');
      expect(a.via, Attribution.viaPlayReferrer);
    });

    test('le referrer de Play, encodé une ou deux fois', () {
      const once = 'utm_source%3Dtiktok%26utm_medium%3Dvideo';
      const twice = 'utm_source%253Dtiktok%2526utm_medium%253Dvideo';
      for (final raw in [once, twice]) {
        final a = Attribution.fromPlayReferrer(raw, at: _t);
        expect(a.source, 'tiktok', reason: raw);
        expect(a.medium, 'video', reason: raw);
      }
    });

    test('Play sans lien marqué : google-play / organic', () {
      final a = Attribution.fromPlayReferrer(
          'utm_source=google-play&utm_medium=organic',
          at: _t);
      expect(a.isPlayOrganic, isTrue);
    });

    test('un referrer vide : une installation directe', () {
      final a = Attribution.fromPlayReferrer('', at: _t);
      expect(a.isDirect, isTrue);
      expect(a.medium, '(none)');
    });

    test('le jeton d\'un chargé public, sans UTM : cp / referral', () {
      final a = Attribution.fromPlayReferrer('referral_token=AbC123', at: _t);
      expect(a.source, 'cp');
      expect(a.medium, 'referral');
      expect(a.referralToken, 'AbC123'); // la casse est gardée
    });

    test('un lien /r/{token} ouvert dans l\'app', () {
      final a = Attribution.fromUri(
          Uri.parse('https://app.ajitfarraj.ma/r/XyZ9?utm_source=whatsapp'),
          at: _t)!;
      expect(a.source, 'whatsapp');
      expect(a.medium, 'referral');
      expect(a.referralToken, 'XyZ9');
      expect(a.via, Attribution.viaDeepLink);
    });

    test('un lien sans UTM ni jeton : rien', () {
      expect(Attribution.fromUri(Uri.parse('https://app.ajitfarraj.ma/show/3')),
          isNull);
    });

    test('une session Branch : le canal et la campagne du lien', () {
      final a = Attribution.fromBranch({
        '+clicked_branch_link': true,
        '~channel': 'Instagram',
        '~feature': 'story',
        '~campaign': 'casting-tri9',
      }, at: _t)!;
      expect(a.source, 'instagram');
      expect(a.medium, 'story');
      expect(a.campaign, 'casting-tri9');
      expect(a.via, Attribution.viaBranch);

      expect(Attribution.fromBranch({'+clicked_branch_link': false}), isNull);
    });

    test('aller-retour JSON', () {
      final a = Attribution.fromPlayReferrer(
          'utm_source=x&utm_medium=y&utm_campaign=z&referral_token=T',
          at: _t);
      final b = Attribution.fromJson(jsonDecode(jsonEncode(a.toJson())))!;
      expect(b.signature, a.signature);
      expect(b.capturedAt, a.capturedAt);
      expect(Attribution.fromJson({'source': 1}), isNull);
    });
  });

  group('marquer un lien partagé', () {
    test('un chargé public, un épisode', () {
      final url = tagReferralShareLink('https://app.ajitfarraj.ma/r/AbC',
          isChargePublic: true, showId: 12, episodeId: 34);
      final q = Uri.parse(url).queryParameters;
      expect(q['utm_source'], 'cp');
      expect(q['utm_medium'], 'referral');
      expect(q['utm_campaign'], 'show-12');
      expect(q['utm_content'], 'ep-34');
      expect(Uri.parse(url).path, '/r/AbC');
    });

    test('un membre ; ce que le lien porte déjà est gardé', () {
      final url = tagReferralShareLink(
          'https://app.ajitfarraj.ma/r/AbC?utm_campaign=noel',
          isChargePublic: false,
          showId: 12);
      final q = Uri.parse(url).queryParameters;
      expect(q['utm_source'], 'member');
      expect(q['utm_medium'], 'share');
      expect(q['utm_campaign'], 'noel');
      expect(q.containsKey('utm_content'), isFalse);
    });

    test('un lien qui ne se lit pas est rendu tel quel', () {
      expect(tagLink('pas un lien', source: 'cp', medium: 'referral'),
          'pas un lien');
    });
  });

  group('le service', () {
    late List<Map<String, dynamic>> sent;

    Future<(ProviderContainer, AttributionService)> make({
      String? token,
      Future<String?> Function()? referrer,
      DateTime Function()? clock,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      sent = [];
      final c = ProviderContainer(overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        authStateProvider.overrideWith(() => _FakeAuth(token)),
        campaignCallerProvider.overrideWithValue(() async =>
            const CampaignCaller(
                deviceId: 'dev-1', platform: 'android', appVersion: '1.1.32')),
        attributionServiceProvider.overrideWith((ref) => AttributionService(
              ref,
              readReferrer: referrer ?? () async => '',
              send: (body) async => sent.add(body),
              clock: clock ?? () => _t,
            )),
      ]);
      await c.read(authStateProvider.future);
      return (c, c.read(attributionServiceProvider));
    }

    test('le referrer n\'est écrit qu\'une fois', () async {
      var reads = 0;
      final (_, svc) = await make(referrer: () async {
        reads++;
        return 'utm_source=instagram&utm_medium=bio';
      });
      await svc.captureInstall();
      await svc.captureInstall();
      expect(reads, 1);
      expect(svc.firstTouch!.source, 'instagram');
    });

    test('une lecture ratée sera retentée au lancement suivant', () async {
      var fail = true;
      final (_, svc) = await make(referrer: () async {
        if (fail) throw Exception('Play indisponible');
        return 'utm_source=tiktok';
      });
      await svc.captureInstall();
      expect(svc.firstTouch, isNull);
      fail = false;
      await svc.captureInstall();
      expect(svc.firstTouch!.source, 'tiktok');
    });

    test('iOS : direct, sauf si un lien ouvre l\'app dans l\'heure', () async {
      var now = _t;
      final (_, svc) = await make(referrer: () async => null, clock: () => now);
      await svc.captureInstall();
      expect(svc.firstTouch!.isDirect, isTrue);

      now = _t.add(const Duration(minutes: 5));
      await svc.recordUri(Uri.parse(
          'https://app.ajitfarraj.ma/r/T1?utm_source=instagram&utm_medium=bio'));
      expect(svc.firstTouch!.source, 'instagram');
      expect(svc.lastTouch!.source, 'instagram');
    });

    test('un lien des jours plus tard ne change que le dernier contact',
        () async {
      var now = _t;
      final (_, svc) = await make(
          referrer: () async => 'utm_source=tiktok&utm_medium=video',
          clock: () => now);
      await svc.captureInstall();
      now = _t.add(const Duration(days: 3));
      await svc.recordUri(
          Uri.parse('https://app.ajitfarraj.ma/r/T1?utm_source=whatsapp'));
      expect(svc.firstTouch!.source, 'tiktok');
      expect(svc.lastTouch!.source, 'whatsapp');
    });

    test('rien n\'est envoyé tant que personne n\'est connecté', () async {
      final (_, svc) = await make(referrer: () async => 'utm_source=instagram');
      await svc.captureInstall();
      expect(sent, isEmpty);
    });

    test('connecté : envoyé une fois, puis seulement quand ça change',
        () async {
      final (_, svc) = await make(
          token: 'tok', referrer: () async => 'utm_source=instagram');
      await svc.captureInstall();
      await svc.sendIfNeeded();
      expect(sent, hasLength(1));
      expect(sent.single['first_touch']['source'], 'instagram');
      expect(sent.single['install_id'], 'dev-1');
      expect(sent.single['platform'], 'android');

      await svc.recordUri(
          Uri.parse('https://app.ajitfarraj.ma/r/T?utm_source=whatsapp'));
      expect(sent, hasLength(2));
      expect(sent.last['last_touch']['source'], 'whatsapp');

      // Déconnecté puis reconnecté : renvoyé au nouveau compte.
      await svc.forgetSent();
      await svc.sendIfNeeded();
      expect(sent, hasLength(3));
    });
  });

  test('Google / Apple : un compte de moins de 10 minutes est une inscription',
      () {
    final now = DateTime.utc(2026, 12, 5, 12);
    expect(
        isFreshAccount(now.subtract(const Duration(minutes: 2)), now), isTrue);
    expect(
        isFreshAccount(now.subtract(const Duration(days: 30)), now), isFalse);
  });
}
