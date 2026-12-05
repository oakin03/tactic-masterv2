// EN: Faz 16 — the online matchmaking algorithm: FIFO pairing (oldest
//     waiting club gets matched first, no skill-based window — the developer's
//     placeholder per the project plan, simple enough to reason about for
//     a first version and easy to replace with rating-bucketed matching
//     later without touching anything else). One HTTP call
//     (POST /joinOnlineQueue, see index.ts) either:
//       (a) finds a waiting opponent, simulates the match server-side
//           (onlineMatchEngine.ts), and atomically writes the shared
//           top-level result doc, both clubs' per-club history copies,
//           both clubs' statsOnline totals, and — if the winner just
//           crossed a milestone — the online tournament trophy count; or
//       (b) finds no one waiting and queues the caller instead.
//     The calling club gets its result (if matched) directly in the HTTP
//     response, so it never has to wait on a Firestore listener; the club
//     that was ALREADY waiting only learns it got matched once its own
//     onlineMatchHistory listener fires (see the main app's
//     online_match_repository.dart).
// TR: Faz 16 — online eşleştirme algoritması: FIFO eşleştirme (en uzun
//     bekleyen kulüp önce eşleşir, yetenek bazlı bir pencere yok — proje
//     planına göre geliştiricinin yer tutucusu, ilk sürüm için akıl yürütmesi
//     yeterince basit ve başka hiçbir şeye dokunmadan ileride rating'e
//     göre gruplanmış eşleştirmeyle değiştirilmesi kolay). Tek bir HTTP
//     çağrısı (POST /joinOnlineQueue, bkz. index.ts) ya:
//       (a) bekleyen bir rakip bulur, maçı sunucu tarafında simüle eder
//           (onlineMatchEngine.ts), ve paylaşılan üst seviye sonuç
//           dokümanını, her iki kulübün kulüp-başına geçmiş kopyasını,
//           her iki kulübün statsOnline toplamlarını ve — kazanan az önce
//           bir dönüm noktasını geçtiyse — online turnuva kupası sayısını
//           atomik olarak yazar; ya da
//       (b) bekleyen kimse bulamaz ve çağıranı kuyruğa alır.
//     Çağıran kulüp, eşleştiyse sonucunu doğrudan HTTP yanıtında alır, bu
//     yüzden asla bir Firestore listener'ını beklemek zorunda kalmaz;
//     ZATEN bekleyen kulüp, eşleştiğini sadece kendi onlineMatchHistory
//     listener'ı tetiklendiğinde öğrenir (bkz. ana uygulamanın
//     online_match_repository.dart'ı).
import { commit, getDocumentFields, queryOldestQueueEntries } from "./firestoreRest";
import { simulateOnlineMatch, TeamMatchStats } from "./onlineMatchEngine";

/// EN: A win crossing a multiple of this many online wins earns the club
/// one online_tournament trophy count. The developer's placeholder per the
/// project plan ("trophies.onlineCount'un gerçek bir hedef olması") — no
/// structured tournament bracket exists yet, so this milestone-based
/// approach is the simplest thing that makes onlineCount a real,
/// server-authoritative target instead of permanently stuck at 0.
/// TR: Bu sayının katı olan bir online galibiyet sayısını geçmek, kulübe
/// bir online_tournament kupa sayısı kazandırır. Proje planına göre
/// geliştiricinin yer tutucusu ("trophies.onlineCount'un gerçek bir hedef
/// olması") — henüz yapılandırılmış bir turnuva braketi yok, bu yüzden bu
/// dönüm-noktası-bazlı yaklaşım, onlineCount'u kalıcı olarak 0'da takılı
/// kalmak yerine gerçek, server-authoritative bir hedef yapan en basit
/// şey.
const ONLINE_WIN_TROPHY_MILESTONE = 5;

export interface JoinQueueRequest {
  clubId: string;
  clubName: string;
  squadAverageRating: number;
  leagueTypeCode: string;
}

export interface MatchedResult {
  matched: true;
  matchId: string;
  opponentName: string;
  homeScore: number;
  awayScore: number;
  stats: { home: TeamMatchStats; away: TeamMatchStats };
}

export interface QueuedResult {
  matched: false;
}

function outcomeFor(myScore: number, opponentScore: number): "win" | "draw" | "loss" {
  if (myScore > opponentScore) return "win";
  if (myScore < opponentScore) return "loss";
  return "draw";
}

async function statsOnlineTransform(clubId: string, myScore: number, opponentScore: number) {
  const result = outcomeFor(myScore, opponentScore);
  return {
    transform: {
      document: `clubs/${clubId}/statsOnline/current`,
      fieldTransforms: [
        { fieldPath: "totalMatches", increment: { integerValue: "1" } },
        { fieldPath: "wins", increment: { integerValue: result === "win" ? "1" : "0" } },
        { fieldPath: "draws", increment: { integerValue: result === "draw" ? "1" : "0" } },
        { fieldPath: "losses", increment: { integerValue: result === "loss" ? "1" : "0" } },
        { fieldPath: "goalsFor", increment: { integerValue: String(myScore) } },
        { fieldPath: "goalsAgainst", increment: { integerValue: String(opponentScore) } },
      ],
    },
  };
}

/// EN: docPath helper mirroring the basePath pattern the Faz 8/14 grant
/// functions use.
/// TR: Faz 8/14 grant fonksiyonlarının kullandığı basePath desenini
/// yansıtan docPath yardımcısı.
function docPath(projectId: string, path: string): string {
  return `projects/${projectId}/databases/(default)/documents/${path}`;
}

async function tryPairAndSimulate({
  accessToken,
  projectId,
  request,
}: {
  accessToken: string;
  projectId: string;
  request: JoinQueueRequest;
}): Promise<MatchedResult | null> {
  const candidates = await queryOldestQueueEntries({ accessToken, projectId, limit: 5 });
  const opponent = candidates.find((entry) => entry.clubId !== request.clubId);
  if (!opponent) return null;

  const outcome = simulateOnlineMatch(request.squadAverageRating, opponent.squadAverageRating);
  const matchId = crypto.randomUUID();
  const playedAt = new Date();

  const myResult = outcomeFor(outcome.scoreA, outcome.scoreB);
  const opponentResult = outcomeFor(outcome.scoreB, outcome.scoreA);
  const winnerClubId = myResult === "win" ? request.clubId : opponentResult === "win" ? opponent.clubId : null;

  const writes: unknown[] = [
    {
      delete: docPath(projectId, `onlineMatchmakingQueue/${opponent.clubId}`),
      currentDocument: { exists: true },
    },
    {
      update: {
        name: docPath(projectId, `onlineMatches/${matchId}`),
        fields: {
          clubAId: { stringValue: request.clubId },
          clubAName: { stringValue: request.clubName },
          clubBId: { stringValue: opponent.clubId },
          clubBName: { stringValue: opponent.clubName },
          scoreA: { integerValue: String(outcome.scoreA) },
          scoreB: { integerValue: String(outcome.scoreB) },
          playedAt: { timestampValue: playedAt.toISOString() },
        },
      },
    },
    matchHistoryWrite(projectId, request.clubId, matchId, {
      opponentName: opponent.clubName,
      homeScore: outcome.scoreA,
      awayScore: outcome.scoreB,
      homeStats: outcome.statsA,
      awayStats: outcome.statsB,
      playedAt,
    }),
    matchHistoryWrite(projectId, opponent.clubId, matchId, {
      opponentName: request.clubName,
      homeScore: outcome.scoreB,
      awayScore: outcome.scoreA,
      homeStats: outcome.statsB,
      awayStats: outcome.statsA,
      playedAt,
    }),
    await statsOnlineTransform(request.clubId, outcome.scoreA, outcome.scoreB),
    await statsOnlineTransform(opponent.clubId, outcome.scoreB, outcome.scoreA),
  ];

  if (winnerClubId) {
    const currentTrophy = await getDocumentFields({
      accessToken,
      projectId,
      path: `clubs/${winnerClubId}/trophies/online_tournament`,
    });
    const currentOnlineCount = (currentTrophy?.onlineCount as number | undefined) ?? 0;
    const newWins =
      ((await getDocumentFields({
        accessToken,
        projectId,
        path: `clubs/${winnerClubId}/statsOnline/current`,
      }))?.wins as number | undefined) ?? 0;
    const winsAfterThisMatch = newWins + 1; // EN/TR: not yet committed above, so +1 accounts for this match.
    if (winsAfterThisMatch % ONLINE_WIN_TROPHY_MILESTONE === 0) {
      writes.push({
        update: {
          name: docPath(projectId, `clubs/${winnerClubId}/trophies/online_tournament`),
          fields: { onlineCount: { integerValue: String(currentOnlineCount + 1) } },
        },
        updateMask: { fieldPaths: ["onlineCount"] },
      });
    }
  }

  try {
    await commit({ accessToken, projectId, writes });
  } catch (error) {
    // EN/TR: The opponent's queue doc was claimed by a concurrent request
    // between our query and our commit — give up this attempt and let the
    // caller fall back to queuing itself; a client-side retry will see an
    // up-to-date queue.
    return null;
  }

  return {
    matched: true,
    matchId,
    opponentName: opponent.clubName,
    homeScore: outcome.scoreA,
    awayScore: outcome.scoreB,
    stats: { home: outcome.statsA, away: outcome.statsB },
  };
}

function matchHistoryWrite(
  projectId: string,
  clubId: string,
  matchId: string,
  {
    opponentName,
    homeScore,
    awayScore,
    homeStats,
    awayStats,
    playedAt,
  }: {
    opponentName: string;
    homeScore: number;
    awayScore: number;
    homeStats: TeamMatchStats;
    awayStats: TeamMatchStats;
    playedAt: Date;
  }
) {
  const statsFields = (stats: TeamMatchStats) => ({
    mapValue: {
      fields: {
        possession: { integerValue: String(stats.possession) },
        shots: { integerValue: String(stats.shots) },
        shotsOnTarget: { integerValue: String(stats.shotsOnTarget) },
        xg: { doubleValue: stats.xg },
        fouls: { integerValue: String(stats.fouls) },
        yellowCards: { integerValue: String(stats.yellowCards) },
        redCards: { integerValue: String(stats.redCards) },
        offside: { integerValue: String(stats.offside) },
        corners: { integerValue: String(stats.corners) },
      },
    },
  });

  return {
    update: {
      name: docPath(projectId, `clubs/${clubId}/onlineMatchHistory/${matchId}`),
      fields: {
        // EN/TR: Field shape matches MatchResult.toFirestoreMap() exactly
        // (see match_result.dart) so the existing client-side
        // MatchResult.fromFirestore can read this doc with zero changes.
        opponentName: { stringValue: opponentName },
        homeScore: { integerValue: String(homeScore) },
        awayScore: { integerValue: String(awayScore) },
        events: { arrayValue: { values: [] } },
        stats: {
          mapValue: {
            fields: { home: statsFields(homeStats), away: statsFields(awayStats) },
          },
        },
        playedAt: { timestampValue: playedAt.toISOString() },
      },
    },
  };
}

async function queueSelf({
  accessToken,
  projectId,
  request,
}: {
  accessToken: string;
  projectId: string;
  request: JoinQueueRequest;
}): Promise<void> {
  await commit({
    accessToken,
    projectId,
    writes: [
      {
        update: {
          name: docPath(projectId, `onlineMatchmakingQueue/${request.clubId}`),
          fields: {
            clubName: { stringValue: request.clubName },
            squadAverageRating: { integerValue: String(Math.trunc(request.squadAverageRating)) },
            leagueTypeCode: { stringValue: request.leagueTypeCode },
            queuedAt: { timestampValue: new Date().toISOString() },
          },
        },
      },
    ],
  });
}

/// EN: Tries once to pair with a waiting opponent; on a concurrent-claim
/// race, tries exactly once more against a freshly re-queried list before
/// giving up and queuing the caller instead.
/// TR: Bekleyen bir rakiple eşleşmeyi bir kez dener; eşzamanlı bir talep
/// çakışmasında, pes edip çağıranı kuyruğa almadan önce taze yeniden
/// sorgulanmış bir listeye karşı tam olarak bir kez daha dener.
export async function joinOnlineQueueOrMatch({
  accessToken,
  projectId,
  request,
}: {
  accessToken: string;
  projectId: string;
  request: JoinQueueRequest;
}): Promise<MatchedResult | QueuedResult> {
  for (let attempt = 0; attempt < 2; attempt++) {
    const matched = await tryPairAndSimulate({ accessToken, projectId, request });
    if (matched) return matched;
  }

  await queueSelf({ accessToken, projectId, request });
  return { matched: false };
}
