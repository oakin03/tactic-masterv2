// EN: Unit tests for LeagueSeasonService (Faz 11 — round-robin season
//     orchestration: matchday recording, AI-vs-AI simulation, standings,
//     and season-end promotion/relegation). Uses fake_cloud_firestore
//     instead of a real Firebase backend.
// TR: LeagueSeasonService için birim testleri (Faz 11 — round-robin sezon
//     yönetimi: maçday kaydı, yapay zeka-yapay zeka simülasyonu, puan
//     durumu, ve sezon sonu terfi/küme düşme). Gerçek bir Firebase backend
//     yerine fake_cloud_firestore kullanır.
import 'dart:math';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/club/data/league_season_repository.dart';
import 'package:tactic_master/features/club/domain/models/league_season.dart';
import 'package:tactic_master/features/club/domain/models/league_type.dart';
import 'package:tactic_master/features/club_history_trophies/data/trophies_repository.dart';
import 'package:tactic_master/features/club_history_trophies/domain/models/trophy.dart';
import 'package:tactic_master/features/match/data/league_season_service.dart';

const _clubId = 'club-1';
const _clubName = 'Test FC';

void main() {
  group('LeagueSeasonService.ensureSeasonExists', () {
    test('generates a fresh 16-team, 30-round season when none exists', () async {
      final firestore = FakeFirebaseFirestore();
      final service = LeagueSeasonService(firestore: firestore, random: Random(1));

      final season = await service.ensureSeasonExists(
        clubId: _clubId,
        clubName: _clubName,
        leagueType: LeagueType.bronze,
        leagueLevel: 5,
      );

      expect(season.teams.length, 16);
      expect(season.teams.first, _clubName);
      expect(season.rounds.length, 30);
      expect(season.standings.length, 16);
      expect(season.teamStrengths.length, 15); // every rival, not the player's own club
    });

    test('returns the existing season if it already matches the club\'s league', () async {
      final firestore = FakeFirebaseFirestore();
      final service = LeagueSeasonService(firestore: firestore, random: Random(1));

      final first = await service.ensureSeasonExists(
        clubId: _clubId,
        clubName: _clubName,
        leagueType: LeagueType.bronze,
        leagueLevel: 5,
      );
      final second = await service.ensureSeasonExists(
        clubId: _clubId,
        clubName: _clubName,
        leagueType: LeagueType.bronze,
        leagueLevel: 5,
      );

      expect(second.teams, first.teams);
      expect(second.rounds.first.fixtures.first.home, first.rounds.first.fixtures.first.home);
    });
  });

  group('LeagueSeasonService.completeMatchday', () {
    test('mid-season: records the result, simulates the round\'s other fixtures, updates standings',
        () async {
      final firestore = FakeFirebaseFirestore();
      final repository = LeagueSeasonRepository(firestore: firestore);
      final service = LeagueSeasonService(
        firestore: firestore,
        seasonRepository: repository,
        random: Random(2),
      );

      final season = await service.ensureSeasonExists(
        clubId: _clubId,
        clubName: _clubName,
        leagueType: LeagueType.bronze,
        leagueLevel: 5,
      );
      final firstRound = season.rounds.first;
      final playerFixture = firstRound.fixtures.firstWhere((f) => f.involves(_clubName));
      final isHome = playerFixture.home == _clubName;

      final result = await service.completeMatchday(
        clubId: _clubId,
        clubName: _clubName,
        leagueType: LeagueType.bronze,
        leagueLevel: 5,
        round: firstRound.round,
        playerScore: 3,
        opponentScore: 1,
        matchId: 'match-abc',
      );

      expect(result, isNull); // season continues, 29 rounds remain

      final updated = await repository.getSeason(_clubId);
      final updatedRound = updated!.rounds.firstWhere((r) => r.round == firstRound.round);
      expect(updatedRound.isPlayed, isTrue);

      final updatedPlayerFixture = updatedRound.fixtures.firstWhere((f) => f.involves(_clubName));
      expect(updatedPlayerFixture.matchId, 'match-abc');
      expect(isHome ? updatedPlayerFixture.homeScore : updatedPlayerFixture.awayScore, 3);
      expect(isHome ? updatedPlayerFixture.awayScore : updatedPlayerFixture.homeScore, 1);

      final playerStanding = updated.standings[_clubName]!;
      expect(playerStanding.played, 1);
      expect(playerStanding.won, 1);
      expect(playerStanding.points, 3);

      // EN/TR: All 8 fixtures in the round should now have scores (7
      // AI-vs-AI simulated + 1 player).
      expect(updatedRound.fixtures.every((f) => f.isPlayed), isTrue);
    });

    test('season end: promotes the club when it finishes in the top 2, wipes old history, awards a trophy on type change',
        () async {
      final firestore = FakeFirebaseFirestore();
      final repository = LeagueSeasonRepository(firestore: firestore);
      final trophiesRepository = TrophiesRepository(firestore: firestore);
      final service = LeagueSeasonService(
        firestore: firestore,
        seasonRepository: repository,
        trophiesRepository: trophiesRepository,
        random: Random(3),
      );

      await firestore.collection('clubs').doc(_clubId).set({
        'name': _clubName,
        'currentLeague': {'type': 'bronze', 'level': 1},
      });

      var season = await service.ensureSeasonExists(
        clubId: _clubId,
        clubName: _clubName,
        leagueType: LeagueType.bronze,
        leagueLevel: 1,
      );

      // EN/TR: Seed the player's standing as the clear leader, and mark
      // every round except the last as already played (with a placeholder
      // result for every fixture) so completing the final round settles
      // the season immediately.
      final rounds = [...season.rounds];
      for (var i = 0; i < rounds.length - 1; i++) {
        rounds[i] = LeagueRound(
          round: rounds[i].round,
          fixtures: [
            for (final f in rounds[i].fixtures) f.withResult(homeScore: 1, awayScore: 0),
          ],
        );
      }
      final standings = {
        for (final team in season.teams) team: const TeamStanding(),
        _clubName: const TeamStanding(played: 29, won: 29, drawn: 0, lost: 0, goalsFor: 90, goalsAgainst: 5),
      };
      season = LeagueSeason(
        leagueTypeCode: season.leagueTypeCode,
        leagueLevel: season.leagueLevel,
        teams: season.teams,
        teamStrengths: season.teamStrengths,
        rounds: rounds,
        standings: standings,
      );
      await repository.saveSeason(_clubId, season);

      final lastRound = rounds.last;

      final result = await service.completeMatchday(
        clubId: _clubId,
        clubName: _clubName,
        leagueType: LeagueType.bronze,
        leagueLevel: 1,
        round: lastRound.round,
        playerScore: 5,
        opponentScore: 0,
        matchId: 'final-match',
      );

      expect(result, isNotNull);
      expect(result!.outcome, SeasonOutcome.promoted);
      expect(result.newType, LeagueType.silver); // bronze level 1 cleared -> silver 5
      expect(result.newLevel, 5);

      final club = await firestore.collection('clubs').doc(_clubId).get();
      expect(club.data()!['currentLeague'], {'type': 'silver', 'level': 5});

      final trophies = await trophiesRepository.watchTrophies(_clubId).first;
      final bronzeTrophy = trophies.firstWhere((t) => t.id == TrophyId.bronze);
      expect(bronzeTrophy.offlineCount, 1);

      // EN/TR: A fresh season should already exist at the new level.
      final newSeason = await repository.getSeason(_clubId);
      expect(newSeason!.leagueTypeCode, 'silver');
      expect(newSeason.leagueLevel, 5);
      expect(newSeason.rounds.every((r) => !r.isPlayed), isTrue);
    });
  });
}
