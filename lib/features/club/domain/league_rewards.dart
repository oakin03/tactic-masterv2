// EN: Placement rewards for finishing 1st or 2nd in a league season (Faz
//     18, project owner spec: "Lig ödüllerinde paketler ve elmaslar olmalı"
//     — league rewards should visibly include packs and diamonds, not just
//     a silent promotion). Scales with the league type being left (a
//     Platinum-season win pays far more than a Bronze one) — the developer's
//     placeholder multipliers per the project plan, to be tuned after user
//     playtesting like every other formula in this codebase. Wired into
//     LeagueSeasonService._settleSeason, which already knows the exact
//     0-indexed final [rank] (0 = 1st, 1 = 2nd) from [LeagueSeason.
//     sortedStandings].
// TR: Bir lig sezonunu 1. ya da 2. bitirmenin sıralama ödülleri (Faz 18,
//     proje sahibi talimatı: "Lig ödüllerinde paketler ve elmaslar olmalı"
//     — lig ödülleri, sessiz bir terfinin ötesinde görünür şekilde paket ve
//     elmas içermeli). Terk edilen lig tipiyle ölçeklenir (bir Platin
//     sezonu kazanmak bir Bronz'dan çok daha fazlasını öder) — bu koddaki
//     her diğer formül gibi, proje planına göre geliştiricinin yer tutucu
//     çarpanları, kullanıcı playtest'i sonrası ince ayar yapılacak.
//     LeagueSeasonService._settleSeason'a bağlanır, ki o zaten
//     [LeagueSeason.sortedStandings]'ten tam 0-indeksli final [rank]'ı
//     bilir (0 = 1., 1 = 2.).
import '../../club/domain/models/league_type.dart';

class LeaguePlacementReward {
  const LeaguePlacementReward({
    required this.diamonds,
    required this.softCurrency,
    required this.packPlayerCount,
  });

  final int diamonds;
  final int softCurrency;

  /// EN: How many newly-generated players this placement grants — the
  /// "paket" (pack) half of the reward.
  /// TR: Bu sıralamanın verdiği yeni üretilmiş oyuncu sayısı — ödülün
  /// "paket" yarısı.
  final int packPlayerCount;
}

int _leagueMultiplier(LeagueType type) => switch (type) {
      LeagueType.bronze => 1,
      LeagueType.silver => 2,
      LeagueType.gold => 3,
      LeagueType.platinum => 5,
    };

/// EN: [rank] is 0-indexed final standing (0 = 1st place, 1 = 2nd place).
/// Returns null outside the top 2 — no placement reward for staying mid-
/// table or being relegated.
/// TR: [rank] 0-indeksli final sıralamasıdır (0 = 1., 1 = 2.). İlk 2'nin
/// dışında null döner — orta sırada kalmanın ya da küme düşmenin bir
/// sıralama ödülü yoktur.
LeaguePlacementReward? leaguePlacementReward({required LeagueType leagueType, required int rank}) {
  final multiplier = _leagueMultiplier(leagueType);
  if (rank == 0) {
    return LeaguePlacementReward(diamonds: 20 * multiplier, softCurrency: 200 * multiplier, packPlayerCount: 2);
  }
  if (rank == 1) {
    return LeaguePlacementReward(diamonds: 10 * multiplier, softCurrency: 100 * multiplier, packPlayerCount: 1);
  }
  return null;
}
