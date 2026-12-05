// EN: Faz 16 — server-authoritative online match simulation. A TypeScript
//     port of the score/stats half of the main app's
//     lib/features/match/domain/match_engine.dart (Knuth's Poisson-sampling
//     algorithm, the same expected-goals formula), deliberately NOT porting
//     the minute-by-minute event generation: the project doc's online mode
//     rule is that a live online match is never watched
//     ("Online maçlarda /home/match/live/*'a hiç girilmez"), so there's no
//     event ticker to feed — only a final score and a stats block, exactly
//     what the existing MatchResult/MatchStats Dart models already need to
//     render the reused FixtureDetailScreen (see online_match_repository.dart
//     on the client side for why no new client-side model was needed). The
//     two engines don't need to be bit-identical — they're independent
//     simulations for two different features (offline solo play vs. online
//     PvP) that happen to share a similar placeholder shape, same "the developer's
//     placeholder math, tuned after playtesting" status as everywhere else.
// TR: Faz 16 — server-authoritative online maç simülasyonu. Ana uygulamanın
//     lib/features/match/domain/match_engine.dart'ının skor/istatistik
//     yarısının bir TypeScript portu (Knuth'un Poisson-örnekleme
//     algoritması, aynı beklenen-gol formülü), bilerek dakika dakika olay
//     üretimini PORTLAMIYOR: proje dokümanının online mod kuralı, canlı bir
//     online maçın asla izlenmemesidir ("Online maçlarda
//     /home/match/live/*'a hiç girilmez"), bu yüzden beslenecek bir olay
//     akışı yok — sadece bir final skoru ve bir istatistik bloğu, mevcut
//     MatchResult/MatchStats Dart modellerinin yeniden kullanılan
//     FixtureDetailScreen'i render etmek için zaten ihtiyaç duyduğu tam
//     olarak bu (yeni bir client-side model gerekmediği için client
//     tarafında online_match_repository.dart'a bakın). İki motorun bit
//     bit aynı olmasına gerek yok — bu projedeki her yerdeki aynı
//     "geliştiricinin yer tutucu matematiği, playtest sonrası ince ayar
//     yapılacak" statüsüyle, benzer bir yer tutucu şekli paylaşan iki farklı
//     özellik (offline tek kişilik oyun vs. online PvP) için bağımsız
//     simülasyonlardır.

function samplePoisson(lambda: number, random: () => number): number {
  const l = Math.exp(-lambda);
  let k = 0;
  let p = 1.0;
  do {
    k++;
    p *= random();
  } while (p > l);
  return k - 1;
}

export interface TeamMatchStats {
  possession: number;
  shots: number;
  shotsOnTarget: number;
  xg: number;
  fouls: number;
  yellowCards: number;
  redCards: number;
  offside: number;
  corners: number;
}

export interface OnlineMatchOutcome {
  scoreA: number;
  scoreB: number;
  statsA: TeamMatchStats;
  statsB: TeamMatchStats;
}

/// EN: [strengthA]/[strengthB] are each club's squad average overall
/// rating (the same input MatchEngine.simulate's `_averageRating` computes
/// client-side offline). Neither side gets a home-advantage bonus — unlike
/// an offline league fixture, an online match has no real home/away venue.
/// TR: [strengthA]/[strengthB], her kulübün kadro ortalama overall
/// rating'i (MatchEngine.simulate'in offline'da client-side hesapladığı
/// `_averageRating` ile aynı girdi). Hiçbir tarafa ev sahibi avantajı
/// bonusu verilmez — offline bir lig fikstüründen farklı olarak, online
/// bir maçın gerçek bir ev/deplasman venue'sü yoktur.
export function simulateOnlineMatch(
  strengthA: number,
  strengthB: number,
  random: () => number = Math.random
): OnlineMatchOutcome {
  const strengthDiff = strengthA - strengthB;
  const expectedA = clamp(1.3 + strengthDiff * 0.05, 0.2, 5.0);
  const expectedB = clamp(1.1 - strengthDiff * 0.05, 0.2, 5.0);

  const scoreA = samplePoisson(expectedA, random);
  const scoreB = samplePoisson(expectedB, random);

  const possessionA = Math.round(clamp(50 + strengthDiff * 1.5, 30, 70));
  const possessionB = 100 - possessionA;

  const shotsA = Math.round(8 + possessionA / 8 + Math.floor(random() * 6));
  const shotsB = Math.round(8 + possessionB / 8 + Math.floor(random() * 6));

  const shotsOnTargetA = clampInt(Math.round(shotsA * (0.35 + random() * 0.2)), scoreA, shotsA);
  const shotsOnTargetB = clampInt(Math.round(shotsB * (0.35 + random() * 0.2)), scoreB, shotsB);

  return {
    scoreA,
    scoreB,
    statsA: buildTeamStats(possessionA, shotsA, shotsOnTargetA, scoreA, random),
    statsB: buildTeamStats(possessionB, shotsB, shotsOnTargetB, scoreB, random),
  };
}

function buildTeamStats(
  possession: number,
  shots: number,
  shotsOnTarget: number,
  goals: number,
  random: () => number
): TeamMatchStats {
  const xg = shotsOnTarget * 0.28 + goals * 0.4 + random() * 0.5;
  return {
    possession,
    shots,
    shotsOnTarget,
    xg: Number(xg.toFixed(2)),
    fouls: 6 + Math.floor(random() * 9),
    // EN/TR: No card events are generated online (no per-player roster is
    // simulated here, just aggregate squad strength) — always 0, honestly
    // reflecting that this engine doesn't model individual players.
    yellowCards: 0,
    redCards: 0,
    offside: Math.floor(random() * 4),
    corners: 2 + Math.floor(random() * 7),
  };
}

function clamp(value: number, min: number, max: number): number {
  return Math.min(Math.max(value, min), max);
}

function clampInt(value: number, min: number, max: number): number {
  return Math.min(Math.max(value, min), max);
}
