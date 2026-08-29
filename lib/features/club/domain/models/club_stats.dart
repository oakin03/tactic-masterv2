// EN: Aggregate club statistics (project doc section 7.1): a running total
//     that survives league promotion, unlike offlineLeagueHistory which is
//     wiped per level (section 6) — this is why these are their own
//     persistent counters rather than something derived from match history.
// TR: Toplu kulüp istatistikleri (proje dokümanı bölüm 7.1): lig terfisinde
//     hayatta kalan çalışan bir toplam, seviye başına silinen
//     offlineLeagueHistory'nin (bölüm 6) aksine — bunların maç geçmişinden
//     türetilen bir şey yerine kendi kalıcı sayaçları olmasının nedeni bu.
class ClubStats {
  const ClubStats({
    required this.totalMatches,
    required this.wins,
    required this.draws,
    required this.losses,
    required this.goalsFor,
    required this.goalsAgainst,
  });

  const ClubStats.zero()
      : totalMatches = 0,
        wins = 0,
        draws = 0,
        losses = 0,
        goalsFor = 0,
        goalsAgainst = 0;

  factory ClubStats.fromFirestore(Map<String, dynamic>? data) {
    if (data == null) return const ClubStats.zero();
    return ClubStats(
      totalMatches: data['totalMatches'] as int? ?? 0,
      wins: data['wins'] as int? ?? 0,
      draws: data['draws'] as int? ?? 0,
      losses: data['losses'] as int? ?? 0,
      goalsFor: data['goalsFor'] as int? ?? 0,
      goalsAgainst: data['goalsAgainst'] as int? ?? 0,
    );
  }

  final int totalMatches;
  final int wins;
  final int draws;
  final int losses;
  final int goalsFor;
  final int goalsAgainst;

  double get winPercentage => totalMatches == 0 ? 0 : (wins / totalMatches) * 100;
}
