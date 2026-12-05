// EN: Winner/runner-up rewards for the online tournament (Faz 19, project
//     owner spec: "turnuvanın kazananına ve ikincisine ödül verilecek").
//     Mirrors lib/features/club/domain/league_rewards.dart's "reward struct
//     + a function returning it" pattern. The diamonds/softCurrency half of
//     the reward is granted server-side by the Worker at the moment the
//     tournament finishes (see workers/src/tournament.ts's
//     TOURNAMENT_WINNER_REWARD/TOURNAMENT_RUNNER_UP_REWARD and
//     tryResolveDueRounds) — Firestore's rules never let a client grant
//     itself diamonds, the same reasoning as every other diamond source in
//     this codebase. [packPlayerCount]/[minPlayerRating]/[maxPlayerRating]
//     are the CLIENT-rolled half: see [rollTournamentRewardPlayer] below and
//     TournamentRepository.claimRewardPack, which reuses this codebase's
//     existing generateAttributes/generateRandomName helpers (the same ones
//     LeagueSeasonService._rollRewardPlayer uses) rather than inventing a
//     third player-generation path. The developer's placeholder numbers per the
//     project plan — tune after playtesting, same status as every other
//     formula in this codebase. The winner's reward is deliberately much
//     bigger than the runner-up's.
// TR: Online turnuva için kazanan/ikinci ödülleri (Faz 19, proje sahibi
//     talimatı: "turnuvanın kazananına ve ikincisine ödül verilecek").
//     lib/features/club/domain/league_rewards.dart'ın "ödül struct'ı + onu
//     döndüren bir fonksiyon" desenini yansıtır. Ödülün diamonds/
//     softCurrency yarısı, turnuva bittiği anda server-side Worker
//     tarafından verilir (bkz. workers/src/tournament.ts'in
//     TOURNAMENT_WINNER_REWARD/TOURNAMENT_RUNNER_UP_REWARD'ı ve
//     tryResolveDueRounds'u) — Firestore kuralları bir client'ın kendine
//     asla elmas veremeyeceğini söyler, bu koddaki her diğer elmas
//     kaynağıyla aynı gerekçe. [packPlayerCount]/[minPlayerRating]/
//     [maxPlayerRating], CLIENT-tarafından zar atılan yarı: aşağıdaki
//     [rollTournamentRewardPlayer]'a ve bu koddaki mevcut
//     generateAttributes/generateRandomName yardımcılarını (aynen
//     LeagueSeasonService._rollRewardPlayer'ın kullandıkları) üçüncü bir
//     oyuncu-üretim yolu icat etmek yerine yeniden kullanan
//     TournamentRepository.claimRewardPack'e bakın. Proje planına göre
//     geliştiricinin yer tutucu sayıları — playtest sonrası ince ayar
//     yapılacak, bu koddaki her diğer formülle aynı statü. Kazananın ödülü
//     bilerek ikincinin ödülünden çok daha büyük.
import 'dart:math';

import '../../player/domain/models/player.dart';
import '../../player/domain/models/player_position.dart';
import '../../player/domain/name_pool.dart';
import '../../player/domain/player_attribute_generator.dart';

class TournamentReward {
  const TournamentReward({
    required this.diamonds,
    required this.softCurrency,
    required this.packPlayerCount,
    required this.minPlayerRating,
    required this.maxPlayerRating,
  });

  /// EN: Display-only mirror of the amount the Worker actually grants —
  /// NOT written by the client itself (see this file's header).
  /// TR: Worker'ın gerçekte verdiği miktarın sadece görüntüleme amaçlı
  /// aynası — client'ın kendisi tarafından yazılmaz (bkz. bu dosyanın
  /// başlığı).
  final int diamonds;
  final int softCurrency;

  /// EN: How many newly-generated players this placement grants — the
  /// "paket" (pack) half of the reward, rolled client-side (see this file's
  /// header).
  /// TR: Bu sıralamanın verdiği yeni üretilmiş oyuncu sayısı — client-side
  /// zar atılan ödülün "paket" yarısı (bkz. bu dosyanın başlığı).
  final int packPlayerCount;

  final int minPlayerRating;
  final int maxPlayerRating;
}

/// EN: Only 1st ([isWinner] true) and 2nd place receive a reward in a
/// single-elimination tournament — there is no "mid-table" here.
/// TR: Tek eleme bir turnuvada sadece 1.lik ([isWinner] true) ve 2.lik bir
/// ödül alır — burada bir "orta sıra" yok.
TournamentReward tournamentRewardFor({required bool isWinner}) {
  if (isWinner) {
    return const TournamentReward(
      diamonds: 200,
      softCurrency: 1000,
      packPlayerCount: 3,
      minPlayerRating: 75,
      maxPlayerRating: 92,
    );
  }
  return const TournamentReward(
    diamonds: 100,
    softCurrency: 500,
    packPlayerCount: 1,
    minPlayerRating: 70,
    maxPlayerRating: 88,
  );
}

/// EN: Rolls one tournament-reward player within [reward]'s rating band —
/// same shape as LeagueSeasonService._rollRewardPlayer, reusing the exact
/// same generateAttributes/generateRandomName helpers for consistency (see
/// this file's header for why no new generation path was invented).
/// TR: [reward]'ın derece bandı içinde bir turnuva-ödülü oyuncusu zarı
/// atar — LeagueSeasonService._rollRewardPlayer ile aynı şekil, tutarlılık
/// için aynı generateAttributes/generateRandomName yardımcılarını yeniden
/// kullanır (neden yeni bir üretim yolu icat edilmediği için bu dosyanın
/// başlığına bakın).
Player rollTournamentRewardPlayer(TournamentReward reward, Random random) {
  final span = reward.maxPlayerRating - reward.minPlayerRating;
  final overallRating = reward.minPlayerRating + random.nextInt(span + 1);
  final potential = (overallRating + random.nextInt(8)).clamp(overallRating, 99);
  final position = PlayerPosition.values[random.nextInt(PlayerPosition.values.length)];

  return Player(
    id: '',
    name: generateRandomName(random),
    position: position,
    overallRating: overallRating,
    age: 18 + random.nextInt(16),
    stamina: 60 + random.nextInt(26),
    potential: potential,
    level: 1,
    attributes: generateAttributes(position: position, overallRating: overallRating, random: random),
  );
}
