// EN: Orchestrates one league matchday (Faz 11 — replaces the old
//     win-count LeaguePromotionService wholesale): records the player's
//     just-played result into the season's schedule, auto-simulates the
//     other 7 fixtures in that same round among the remaining 15 clubs
//     (score-only, via MatchEngine.simulateScoreOnly, so the standings
//     table stays alive without the player ever watching those matches),
//     updates the standings for all 8 results, and — once every one of the
//     season's 30 rounds is played — settles the season: sorts the table,
//     promotes the top 2 (project doc section 8.1's "one trophy per league
//     type" rule still applies when promotion crosses a type boundary),
//     relegates the bottom 2, wipes the just-finished level's match history
//     (matching the old service's "eski fikstürler artık kullanılamaz"
//     behavior, now triggered at season end rather than per-3-wins), and
//     generates a fresh season at wherever the club ends up (even if that's
//     the same level — a mid-table finish still starts a brand-new
//     16-team season with a freshly drawn set of rivals).
// TR: Bir lig maçdayını yönetir (Faz 11 — eski galibiyet-sayısı
//     LeaguePromotionService'in tamamen yerini alır): oyuncunun az önce
//     oynadığı sonucu sezonun fikstürüne kaydeder, aynı turdaki diğer 7
//     fikstürü kalan 15 kulüp arasında otomatik simüle eder (sadece skor,
//     MatchEngine.simulateScoreOnly ile, böylece puan durumu tablosu
//     oyuncu o maçları hiç izlemeden canlı kalır), 8 sonucun tamamı için
//     puan durumunu günceller, ve — sezonun 30 turunun tamamı oynanınca —
//     sezonu sonuçlandırır: tabloyu sıralar, ilk 2'yi terfi ettirir (proje
//     dokümanı bölüm 8.1'in "lig türü başına bir kupa" kuralı terfi bir tür
//     sınırını geçtiğinde hâlâ uygulanır), son 2'yi küme düşürür, az önce
//     tamamlanan seviyenin maç geçmişini siler (eski servisin "eski
//     fikstürler artık kullanılamaz" davranışıyla aynı, artık 3-galibiyette
//     değil sezon sonunda tetiklenir), ve kulübün nereye düştüğüyle
//     (aynı seviyede kalsa bile — orta sıra bir bitiriş bile taze seçilmiş
//     bir rakip setiyle yepyeni 16 takımlı bir sezon başlatır) yeni bir
//     sezon üretir.
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../club/data/league_season_repository.dart';
import '../../club/domain/league_progression.dart';
import '../../club/domain/league_rewards.dart';
import '../../club/domain/models/league_season.dart';
import '../../club/domain/models/league_type.dart';
import '../../club/domain/rival_club_names.dart';
import '../../club/domain/round_robin_scheduler.dart';
import '../../club_history_trophies/data/trophies_repository.dart';
import '../../club_history_trophies/domain/models/trophy.dart';
import '../../player/domain/models/player.dart';
import '../../player/domain/models/player_position.dart';
import '../../player/domain/name_pool.dart';
import '../../player/domain/player_attribute_generator.dart';
import '../domain/match_engine.dart';

enum SeasonOutcome { promoted, relegated, stayed }

class SeasonEndResult {
  const SeasonEndResult({
    required this.newType,
    required this.newLevel,
    required this.outcome,
  });

  final LeagueType newType;
  final int newLevel;
  final SeasonOutcome outcome;
}

/// EN: Placeholder AI-strength ranges per league type, so higher leagues
/// field tougher rivals — the developer's placeholder per the project plan.
/// TR: Daha yüksek liglerin daha zorlu rakiplerle oynaması için lig türü
/// başına yer tutucu yapay zeka güç aralıkları — proje planına göre
/// geliştiricinin yer tutucusu.
const _strengthRangeByLeagueType = <LeagueType, (int min, int max)>{
  LeagueType.bronze: (50, 65),
  LeagueType.silver: (58, 72),
  LeagueType.gold: (66, 80),
  LeagueType.platinum: (74, 88),
};

class LeagueSeasonService {
  LeagueSeasonService({
    FirebaseFirestore? firestore,
    LeagueSeasonRepository? seasonRepository,
    TrophiesRepository? trophiesRepository,
    MatchEngine? matchEngine,
    Random? random,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _seasonRepository = seasonRepository ?? LeagueSeasonRepository(firestore: firestore),
        _trophiesRepository = trophiesRepository ?? TrophiesRepository(firestore: firestore),
        _matchEngine = matchEngine ?? MatchEngine(random: random),
        _random = random ?? Random();

  final FirebaseFirestore _firestore;
  final LeagueSeasonRepository _seasonRepository;
  final TrophiesRepository _trophiesRepository;
  final MatchEngine _matchEngine;
  final Random _random;

  /// EN: Returns the current season, generating a fresh one first if none
  /// exists yet (a brand-new club, or one that reached Faz 11's league
  /// system for the first time without ever having one).
  /// TR: Mevcut sezonu döner, henüz yoksa önce taze bir tane üretir
  /// (yepyeni bir kulüp, ya da Faz 11'in lig sistemine hiç sezonu olmadan
  /// ilk kez ulaşan biri).
  Future<LeagueSeason> ensureSeasonExists({
    required String clubId,
    required String clubName,
    required LeagueType leagueType,
    required int leagueLevel,
  }) async {
    final existing = await _seasonRepository.getSeason(clubId);
    if (existing != null &&
        existing.leagueTypeCode == leagueType.code &&
        existing.leagueLevel == leagueLevel) {
      return existing;
    }

    final season = _generateSeason(
      clubName: clubName,
      leagueType: leagueType,
      leagueLevel: leagueLevel,
    );
    await _seasonRepository.saveSeason(clubId, season);
    return season;
  }

  LeagueSeason _generateSeason({
    required String clubName,
    required LeagueType leagueType,
    required int leagueLevel,
  }) {
    final shuffledRivals = [...rivalClubNamePool]..shuffle(_random);
    final rivals = shuffledRivals.take(15).toList();
    final teams = [clubName, ...rivals];

    final (min, max) = _strengthRangeByLeagueType[leagueType]!;
    final teamStrengths = {
      for (final rival in rivals) rival: min + _random.nextInt(max - min + 1),
    };

    final pairingsByRound = generateDoubleRoundRobin(teams);
    final rounds = [
      for (var i = 0; i < pairingsByRound.length; i++)
        LeagueRound(
          round: i + 1,
          fixtures: [
            for (final fixture in pairingsByRound[i])
              LeaguePairing(home: fixture.home, away: fixture.away),
          ],
        ),
    ];

    return LeagueSeason(
      leagueTypeCode: leagueType.code,
      leagueLevel: leagueLevel,
      teams: teams,
      teamStrengths: teamStrengths,
      rounds: rounds,
      standings: {for (final team in teams) team: const TeamStanding()},
    );
  }

  /// EN: Call right after saving the player's own match result. Records it
  /// into the season, simulates the round's other 7 fixtures, updates
  /// standings, and settles/regenerates the season if that was the last
  /// unplayed round. Returns null if the season continues (the common
  /// case — most matches don't end a season).
  /// TR: Oyuncunun kendi maç sonucunu kaydettikten hemen sonra çağırın.
  /// Bunu sezona kaydeder, turun diğer 7 fikstürünü simüle eder, puan
  /// durumunu günceller, ve bu son oynanmamış turdaysa sezonu sonuçlandırır/
  /// yeniden üretir. Sezon devam ediyorsa null döner (yaygın durum — çoğu
  /// maç bir sezonu bitirmez).
  Future<SeasonEndResult?> completeMatchday({
    required String clubId,
    required String clubName,
    required LeagueType leagueType,
    required int leagueLevel,
    required int round,
    required int playerScore,
    required int opponentScore,
    required String matchId,
  }) async {
    final season = await _seasonRepository.getSeason(clubId);
    if (season == null) return null;

    final targetRound = season.rounds.firstWhere((r) => r.round == round);
    final playerFixtureIndex =
        targetRound.fixtures.indexWhere((f) => f.involves(clubName));
    final playerFixture = targetRound.fixtures[playerFixtureIndex];
    final playerIsHome = playerFixture.home == clubName;

    final updatedFixtures = [...targetRound.fixtures];
    updatedFixtures[playerFixtureIndex] = playerFixture.withResult(
      homeScore: playerIsHome ? playerScore : opponentScore,
      awayScore: playerIsHome ? opponentScore : playerScore,
      matchId: matchId,
    );

    // EN/TR: Simulate every other fixture in this round (score-only).
    for (var i = 0; i < updatedFixtures.length; i++) {
      if (i == playerFixtureIndex) continue;
      final fixture = updatedFixtures[i];
      final homeStrength = (season.teamStrengths[fixture.home] ?? 60).toDouble();
      final awayStrength = (season.teamStrengths[fixture.away] ?? 60).toDouble();
      final (homeGoals, awayGoals) = _matchEngine.simulateScoreOnly(
        homeStrength: homeStrength,
        awayStrength: awayStrength,
      );
      updatedFixtures[i] = fixture.withResult(homeScore: homeGoals, awayScore: awayGoals);
    }

    final updatedStandings = Map<String, TeamStanding>.from(season.standings);
    for (final fixture in updatedFixtures) {
      final homeStanding = updatedStandings[fixture.home] ?? const TeamStanding();
      final awayStanding = updatedStandings[fixture.away] ?? const TeamStanding();
      updatedStandings[fixture.home] =
          homeStanding.withMatchResult(scored: fixture.homeScore!, conceded: fixture.awayScore!);
      updatedStandings[fixture.away] =
          awayStanding.withMatchResult(scored: fixture.awayScore!, conceded: fixture.homeScore!);
    }

    final updatedRounds = [...season.rounds];
    updatedRounds[round - 1] = LeagueRound(round: round, fixtures: updatedFixtures);

    final updatedSeason = season.copyWith(rounds: updatedRounds, standings: updatedStandings);

    if (!updatedSeason.isSeasonComplete) {
      await _seasonRepository.saveSeason(clubId, updatedSeason);
      return null;
    }

    return _settleSeason(clubId: clubId, clubName: clubName, season: updatedSeason);
  }

  Future<SeasonEndResult> _settleSeason({
    required String clubId,
    required String clubName,
    required LeagueSeason season,
  }) async {
    final ranked = season.sortedStandings;
    final playerRank = ranked.indexWhere((entry) => entry.key == clubName);
    final currentType = LeagueType.fromCode(season.leagueTypeCode);
    final currentLevel = season.leagueLevel;

    LeagueType newType = currentType;
    int newLevel = currentLevel;
    var outcome = SeasonOutcome.stayed;

    if (playerRank < leaguePromotionZoneSize) {
      final promoted = nextLeague(currentType, currentLevel);
      if (promoted != null) {
        newType = promoted.$1;
        newLevel = promoted.$2;
        outcome = SeasonOutcome.promoted;
      }
    } else if (playerRank >= ranked.length - leagueRelegationZoneSize) {
      final relegated = previousLeague(currentType, currentLevel);
      if (relegated != null) {
        newType = relegated.$1;
        newLevel = relegated.$2;
        outcome = SeasonOutcome.relegated;
      }
    }

    // EN/TR: Wipe the just-finished level's match history — matches
    // shown/tappable from the fixtures screen are only ever this season's.
    final oldMatchesSnapshot = await _firestore
        .collection('clubs')
        .doc(clubId)
        .collection('offlineLeagueHistory')
        .doc('${currentType.code}_$currentLevel')
        .collection('matches')
        .get();
    final batch = _firestore.batch();
    for (final doc in oldMatchesSnapshot.docs) {
      batch.delete(doc.reference);
    }
    batch.update(_firestore.collection('clubs').doc(clubId), {
      'currentLeague': {'type': newType.code, 'level': newLevel},
    });

    // EN: Faz 18 — 1st/2nd place placement rewards (see league_rewards.dart's
    //     header). Folded into the same batch as the league-level update
    //     above since neither depends on the other's result.
    // TR: Faz 18 — 1./2. sıralama ödülleri (bkz. league_rewards.dart'ın
    //     başlığı). Yukarıdaki lig-seviyesi güncellemesiyle aynı batch'e
    //     eklendi, çünkü ikisi de birbirinin sonucuna bağlı değil.
    final reward = leaguePlacementReward(leagueType: currentType, rank: playerRank);
    if (reward != null) {
      final clubRef = _firestore.collection('clubs').doc(clubId);
      batch.set(
        clubRef.collection('wallet').doc('current'),
        {
          'diamonds': FieldValue.increment(reward.diamonds),
          'softCurrency': FieldValue.increment(reward.softCurrency),
        },
        SetOptions(merge: true),
      );
      for (var i = 0; i < reward.packPlayerCount; i++) {
        batch.set(clubRef.collection('players').doc(), _rollRewardPlayer(currentType).toFirestoreMap());
      }
    }

    await batch.commit();

    if (outcome == SeasonOutcome.promoted && newType != currentType) {
      final trophyId = TrophyId.values.firstWhere((id) => id.code == currentType.code);
      await _trophiesRepository.incrementOfflineTrophy(clubId, trophyId);
    }

    final nextSeason = _generateSeason(clubName: clubName, leagueType: newType, leagueLevel: newLevel);
    await _seasonRepository.saveSeason(clubId, nextSeason);

    return SeasonEndResult(newType: newType, newLevel: newLevel, outcome: outcome);
  }

  /// EN: Rolls one placement-reward player, rated a little above the
  /// league's own AI-strength range (see [_strengthRangeByLeagueType]) so a
  /// 1st/2nd place finish's "paket" half feels like a genuine reward rather
  /// than a randomly-average squad filler.
  /// TR: Bir sıralama-ödülü oyuncusu üretir, ligin kendi yapay zeka güç
  /// aralığının (bkz. [_strengthRangeByLeagueType]) biraz üzerinde
  /// derecelendirilmiş, böylece 1./2. sıralamayla bitirmenin "paket" yarısı
  /// rastgele-ortalama bir kadro doldurucusu değil gerçek bir ödül gibi
  /// hissettirir.
  Player _rollRewardPlayer(LeagueType leagueType) {
    final (min, max) = _strengthRangeByLeagueType[leagueType]!;
    final overallRating = (min + 8 + _random.nextInt(max - min + 8)).clamp(30, 99);
    final potential = (overallRating + _random.nextInt(10)).clamp(overallRating, 99);
    final position = PlayerPosition.values[_random.nextInt(PlayerPosition.values.length)];

    return Player(
      id: '',
      name: generateRandomName(_random),
      position: position,
      overallRating: overallRating,
      age: 18 + _random.nextInt(16),
      stamina: 60 + _random.nextInt(26),
      potential: potential,
      level: 1,
      attributes: generateAttributes(position: position, overallRating: overallRating, random: _random),
    );
  }
}
