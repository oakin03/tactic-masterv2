// EN: Unit tests for MatchEngine's placeholder simulation math and for the
//     MatchResult/MatchEvent/MatchStats Firestore round-trip.
// TR: MatchEngine'in yer tutucu simülasyon matematiği ve MatchResult/
//     MatchEvent/MatchStats Firestore gidiş-dönüşü için birim testleri.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/match/domain/match_engine.dart';
import 'package:tactic_master/features/match/domain/models/match_event.dart';
import 'package:tactic_master/features/match/domain/models/match_result.dart';
import 'package:tactic_master/features/match/domain/models/match_stats.dart';
import 'package:tactic_master/features/player/domain/models/player.dart';
import 'package:tactic_master/features/player/domain/models/player_position.dart';

List<Player> _squadOf(int rating) {
  const positions = [
    PlayerPosition.goalkeeper,
    PlayerPosition.leftBack,
    PlayerPosition.centerBack,
    PlayerPosition.centerBack,
    PlayerPosition.rightBack,
    PlayerPosition.defensiveMidfielder,
    PlayerPosition.centralMidfielder,
    PlayerPosition.centralMidfielder,
    PlayerPosition.leftWinger,
    PlayerPosition.striker,
    PlayerPosition.rightWinger,
  ];
  return [
    for (var i = 0; i < positions.length; i++)
      Player(
        id: 'p$i',
        name: 'Player $i',
        position: positions[i],
        overallRating: rating,
        age: 25,
        stamina: 75,
        potential: rating,
        level: 1,
      ),
  ];
}

void main() {
  group('MatchEngine.generateOpponentSquad', () {
    test('generates 11 players scattered around the given average rating', () {
      final engine = MatchEngine(random: Random(1));
      final squad = engine.generateOpponentSquad(60);

      expect(squad.length, 11);
      for (final player in squad) {
        expect(player.overallRating, inInclusiveRange(30, 99));
        expect((player.overallRating - 60).abs(), lessThanOrEqualTo(5));
      }
    });
  });

  group('MatchEngine.simulate', () {
    test('a much stronger home side scores more often across many simulations',
        () {
      final engine = MatchEngine(random: Random(42));
      final strongHome = _squadOf(90);
      final weakAway = _squadOf(40);

      var homeWinsOrDraws = 0;
      const trials = 60;
      for (var i = 0; i < trials; i++) {
        final result = engine.simulate(
          homeStartingXI: strongHome,
          awayStartingXI: weakAway,
          opponentName: 'Test Opponent',
        );
        if (result.homeScore >= result.awayScore) homeWinsOrDraws++;
      }

      // EN: Not deterministic by design (placeholder math has randomness),
      //     but a 50-rating-point gap should dominate the vast majority of
      //     simulated outcomes.
      // TR: Tasarım gereği deterministik değil (yer tutucu matematikte
      //     rastgelelik var), ama 50 ratinglik bir fark simüle edilen
      //     sonuçların büyük çoğunluğuna hakim olmalı.
      expect(homeWinsOrDraws, greaterThan(trials * 0.7));
    });

    test('goal events count matches the reported score for each side', () {
      final engine = MatchEngine(random: Random(7));
      final result = engine.simulate(
        homeStartingXI: _squadOf(65),
        awayStartingXI: _squadOf(60),
        opponentName: 'Test Opponent',
      );

      final homeGoalEvents = result.events
          .where((e) => e.type == MatchEventType.goal && e.side == MatchSide.home)
          .length;
      final awayGoalEvents = result.events
          .where((e) => e.type == MatchEventType.goal && e.side == MatchSide.away)
          .length;

      expect(homeGoalEvents, result.homeScore);
      expect(awayGoalEvents, result.awayScore);
    });

    test('events are sorted by minute', () {
      final engine = MatchEngine(random: Random(3));
      final result = engine.simulate(
        homeStartingXI: _squadOf(70),
        awayStartingXI: _squadOf(65),
        opponentName: 'Test Opponent',
      );

      for (var i = 1; i < result.events.length; i++) {
        expect(
          result.events[i].minute,
          greaterThanOrEqualTo(result.events[i - 1].minute),
        );
      }
    });

    test('stats possession always sums to 100 and stays within [30, 70]', () {
      final engine = MatchEngine(random: Random(11));
      final result = engine.simulate(
        homeStartingXI: _squadOf(80),
        awayStartingXI: _squadOf(50),
        opponentName: 'Test Opponent',
      );

      expect(
        result.stats.home.possession + result.stats.away.possession,
        100,
      );
      expect(result.stats.home.possession, inInclusiveRange(30, 70));
    });

    test('goal and card events carry the scoring/carded player\'s id (Faz 12)', () {
      final engine = MatchEngine(random: Random(9));
      final home = _squadOf(75);
      final homeSquadIds = home.map((p) => p.id).toSet();
      var sawAtLeastOneHomeEvent = false;

      for (var i = 0; i < 20; i++) {
        final result = engine.simulate(
          homeStartingXI: home,
          awayStartingXI: _squadOf(60),
          opponentName: 'Test Opponent',
        );
        for (final event in result.events.where((e) => e.side == MatchSide.home)) {
          sawAtLeastOneHomeEvent = true;
          expect(event.playerId, isNotNull);
          expect(homeSquadIds, contains(event.playerId));
        }
      }

      expect(sawAtLeastOneHomeEvent, isTrue);
    });

    test('does not crash with an empty starting XI', () {
      final engine = MatchEngine(random: Random(5));
      final result = engine.simulate(
        homeStartingXI: const [],
        awayStartingXI: const [],
        opponentName: 'Test Opponent',
      );

      expect(result.homeScore, greaterThanOrEqualTo(0));
      expect(result.awayScore, greaterThanOrEqualTo(0));
    });
  });

  group('MatchResult Firestore mapping', () {
    test('fromFirestore(toFirestoreMap()) round-trips all fields', () {
      final original = MatchResult(
        opponentName: 'Rakip SK',
        homeScore: 2,
        awayScore: 1,
        events: const [
          MatchEvent(
            minute: 23,
            type: MatchEventType.goal,
            side: MatchSide.home,
            playerName: 'Emre Yildiz',
          ),
          MatchEvent(
            minute: 60,
            type: MatchEventType.yellowCard,
            side: MatchSide.away,
            playerName: 'Furkan Aydogan',
          ),
        ],
        stats: const MatchStats(
          home: TeamMatchStats(
            possession: 55,
            shots: 12,
            shotsOnTarget: 5,
            xg: 1.8,
            fouls: 9,
            yellowCards: 1,
            redCards: 0,
            offside: 2,
            corners: 5,
          ),
          away: TeamMatchStats(
            possession: 45,
            shots: 8,
            shotsOnTarget: 3,
            xg: 1.1,
            fouls: 11,
            yellowCards: 2,
            redCards: 0,
            offside: 1,
            corners: 3,
          ),
        ),
        playedAt: DateTime.utc(2026, 1, 15, 20, 0),
      );

      final map = original.toFirestoreMap();
      final restored = MatchResult.fromFirestore(map);

      expect(restored.opponentName, original.opponentName);
      expect(restored.homeScore, original.homeScore);
      expect(restored.awayScore, original.awayScore);
      expect(restored.events.length, original.events.length);
      expect(restored.events.first.playerName, 'Emre Yildiz');
      expect(restored.stats.home.possession, 55);
      expect(restored.stats.away.xg, 1.1);
      // EN: Compare the instant, not the representation — Timestamp.toDate()
      //     returns local time, while `original` was built with DateTime.utc.
      // TR: Temsili değil, anı karşılaştır — Timestamp.toDate() yerel zaman
      //     döner, `original` ise DateTime.utc ile oluşturuldu.
      expect(
        restored.playedAt.millisecondsSinceEpoch,
        original.playedAt.millisecondsSinceEpoch,
      );
    });
  });
}
