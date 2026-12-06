/// Le classement des chargés publics (`GET /api/me/charge-public/ranking`).
///
/// D'un autre chargé public, l'app ne reçoit que son rang, son prénom et
/// l'initiale de son nom, sa photo et le nombre de personnes venues — jamais
/// son argent. Public Media n'y est jamais.
library;

enum CpRankingPeriod {
  month('month'),
  days7('7'),
  days30('30'),
  all('all');

  const CpRankingPeriod(this.api);
  final String api;
}

class CpRankRow {
  const CpRankRow({
    required this.rank,
    required this.name,
    required this.came,
    this.avatarUrl,
    this.isMe = false,
  });

  final int rank;
  final String name;
  final String? avatarUrl;
  final int came;
  final bool isMe;

  factory CpRankRow.fromJson(Map<String, dynamic> j) => CpRankRow(
        rank: _int(j['rank']) ?? 0,
        name: j['name'] as String? ?? '—',
        avatarUrl: j['avatar_url'] as String?,
        came: _int(j['came']) ?? 0,
        isMe: j['is_me'] == true,
      );
}

class CpRankMe {
  const CpRankMe({
    this.rank,
    this.came = 0,
    this.newCount = 0,
    this.gapToNext,
    this.nextName,
    this.gapToEnter,
    this.gapToFirst,
  });

  /// Null tant qu'il n'a fait venir personne sur la période.
  final int? rank;
  final int came;
  final int newCount;

  /// Combien de personnes de plus pour dépasser celui juste devant.
  final int? gapToNext;
  final String? nextName;

  /// Pas encore classé : combien pour entrer.
  final int? gapToEnter;
  final int? gapToFirst;

  factory CpRankMe.fromJson(Map<String, dynamic>? j) => j == null
      ? const CpRankMe()
      : CpRankMe(
          rank: _int(j['rank']),
          came: _int(j['came']) ?? 0,
          newCount: _int(j['new']) ?? 0,
          gapToNext: _int(j['gap_to_next']),
          nextName: j['next_name'] as String?,
          gapToEnter: _int(j['gap_to_enter']),
          gapToFirst: _int(j['gap_to_first']),
        );
}

class CpRankingShow {
  const CpRankingShow(this.id, this.title);
  final int id;
  final String title;
}

class CpRanking {
  const CpRanking({
    required this.total,
    required this.me,
    required this.top,
    this.prize,
    this.shows = const [],
  });

  /// Combien de chargés publics sont classés (au moins une personne venue).
  final int total;
  final CpRankMe me;
  final List<CpRankRow> top;

  /// Le texte de la récompense, écrit par l'équipe ; null : pas de bandeau.
  final String? prize;
  final List<CpRankingShow> shows;

  factory CpRanking.fromJson(Map<String, dynamic> j) {
    final top = j['top'];
    final shows = j['shows'];
    return CpRanking(
      total: _int(j['total']) ?? 0,
      me: CpRankMe.fromJson(
          j['me'] is Map<String, dynamic> ? j['me'] as Map<String, dynamic> : null),
      top: top is List
          ? top.whereType<Map<String, dynamic>>().map(CpRankRow.fromJson).toList()
          : const [],
      prize: (j['prize'] as String?)?.trim().isNotEmpty == true
          ? (j['prize'] as String).trim()
          : null,
      shows: shows is List
          ? shows
              .whereType<Map<String, dynamic>>()
              .map((s) => CpRankingShow(_int(s['id']) ?? 0, s['title'] as String? ?? '—'))
              .toList()
          : const [],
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
