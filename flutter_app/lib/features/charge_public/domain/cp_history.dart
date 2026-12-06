/// L'historique de l'argent du chargé public : chaque dirham qui entre, qui
/// sort, ou qu'on lui reprend, avec sa raison.
///
/// Servi par `GET /api/me/charge-public/history` (ChargePublicLedger côté
/// serveur). La somme de toutes les lignes est son solde : quand on lui
/// reprend un soir, l'historique garde le gain ET la reprise, avec la raison.
library;

/// Les filtres de l'historique : le groupe de la ligne…
enum CpHistoryGroup {
  all(null),
  gain('gain'),
  withdrawal('withdrawal'),
  correction('correction');

  const CpHistoryGroup(this.api);
  final String? api;
}

/// … et la période.
enum CpHistoryPeriod {
  month('month'),
  days30('30'),
  days90('90'),
  all(null);

  const CpHistoryPeriod(this.api);
  final String? api;
}

class CpHistoryEntry {
  const CpHistoryEntry({
    required this.id,
    required this.kind,
    required this.group,
    required this.amount,
    this.at,
    this.guestName,
    this.guestAvatarUrl,
    this.show,
    this.episodeDate,
    this.counterpart,
    this.reason,
    this.label,
    this.was,
    this.visit,
    this.people,
    this.moved = false,
  });

  final String id;

  /// guest | returned | swap_in | walk_in | own_visit | staff_pay |
  /// transfer_in | credit | payment | taken | duplicate | swap_out | left |
  /// transfer_out | debit
  final String kind;

  /// gain | withdrawal | correction
  final String group;

  /// Signé : + entre, − sort. 0 pour un invité parti avant la fin (voir [was]).
  final int amount;
  final DateTime? at;
  final String? guestName;
  final String? guestAvatarUrl;
  final String? show;
  final DateTime? episodeDate;

  /// L'autre chargé public (ou membre du staff) concerné.
  final String? counterpart;

  /// first_cp | duplicate | not_worked | left | unwell | excluded | other
  final String? reason;

  /// Le libellé de l'équipe (gain à la main, note d'un paiement), ou le poste
  /// pour une paie du staff.
  final String? label;

  /// Ce que le passage aurait rapporté (parti avant la fin).
  final int? was;
  final int? visit;
  final int? people;

  /// Un gain qui a ensuite été repris : la ligne de la reprise suit.
  final bool moved;

  bool get isCorrection => group == 'correction';
  bool get isWithdrawal => group == 'withdrawal';

  /// Les lignes qui disent qu'on lui a repris de l'argent : signalées.
  bool get isTakeBack =>
      kind == 'taken' ||
      kind == 'duplicate' ||
      kind == 'swap_out' ||
      kind == 'left' ||
      kind == 'debit';

  factory CpHistoryEntry.fromJson(Map<String, dynamic> j) {
    final guest = j['guest'];
    return CpHistoryEntry(
      id: j['id']?.toString() ?? '',
      kind: j['kind'] as String? ?? 'guest',
      group: j['group'] as String? ?? 'gain',
      amount: _int(j['amount']) ?? 0,
      at: _date(j['at']),
      guestName: guest is Map ? guest['name'] as String? : null,
      guestAvatarUrl: guest is Map ? guest['avatar_url'] as String? : null,
      show: j['show'] as String?,
      episodeDate: _date(j['episode_date']),
      counterpart: j['counterpart'] as String?,
      reason: j['reason'] as String?,
      label: j['label'] as String?,
      was: _int(j['was']),
      visit: _int(j['visit']),
      people: _int(j['people']),
      moved: j['moved'] == true,
    );
  }
}

class CpHistorySummary {
  const CpHistorySummary({
    this.totalIn = 0,
    this.totalOut = 0,
    this.net = 0,
    this.count = 0,
    this.corrections = 0,
  });

  final int totalIn;
  final int totalOut;
  final int net;
  final int count;
  final int corrections;

  factory CpHistorySummary.fromJson(Map<String, dynamic>? j) => j == null
      ? const CpHistorySummary()
      : CpHistorySummary(
          totalIn: _int(j['in']) ?? 0,
          totalOut: _int(j['out']) ?? 0,
          net: _int(j['net']) ?? 0,
          count: _int(j['count']) ?? 0,
          corrections: _int(j['corrections']) ?? 0,
        );
}

class CpHistoryPage {
  const CpHistoryPage({
    required this.entries,
    required this.page,
    required this.lastPage,
    required this.total,
    required this.summary,
  });

  final List<CpHistoryEntry> entries;
  final int page;
  final int lastPage;
  final int total;
  final CpHistorySummary summary;

  bool get hasMore => page < lastPage;

  factory CpHistoryPage.fromJson(Map<String, dynamic> j) {
    final meta = j['meta'] is Map<String, dynamic>
        ? j['meta'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final data = j['data'];
    return CpHistoryPage(
      entries: data is List
          ? data
              .whereType<Map<String, dynamic>>()
              .map(CpHistoryEntry.fromJson)
              .toList()
          : const [],
      page: _int(meta['page']) ?? 1,
      lastPage: _int(meta['last_page']) ?? 1,
      total: _int(meta['total']) ?? 0,
      summary: CpHistorySummary.fromJson(
          j['summary'] is Map<String, dynamic> ? j['summary'] : null),
    );
  }
}

int? _int(dynamic v) => v is int
    ? v
    : v is num
        ? v.toInt()
        : v is String
            ? int.tryParse(v)
            : null;

DateTime? _date(dynamic v) =>
    v is String && v.isNotEmpty ? DateTime.tryParse(v)?.toLocal() : null;
