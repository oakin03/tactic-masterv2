// EN: Unit tests for liveStatsAt — scaling final match stats to a
//     progressively-revealed state at a given minute (project doc section
//     4's "stats update throughout the match").
// TR: liveStatsAt için birim testleri — nihai maç istatistiklerini belirli
//     bir dakikada kademeli olarak açığa çıkan bir duruma ölçekler (proje
//     dokümanı bölüm 4'ün "istatistikler maç boyunca güncellenecek"i).
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/match/domain/live_stats_calculator.dart';
import 'package:tactic_master/features/match/domain/models/match_event.dart';
import 'package:tactic_master/features/match/domain/models/match_result.dart';
import 'package:tactic_master/features/match/domain/models/match_stats.dart';

void main() {
  final result = MatchResult(
    opponentName: 'Test Opponent',
    homeScore: 1,
    awayScore: 1,
    events: const [
      MatchEvent(minute: 30, type: MatchEventType.yellowCard, side: MatchSide.home, playerName: 'A'),
      MatchEvent(minute: 80, type: MatchEventType.yellowCard, side: MatchSide.home, playerName: 'B'),
      MatchEvent(minute: 50, type: MatchEventType.redCard, side: MatchSide.away, playerName: 'C'),
    ],
    stats: const MatchStats(
      home: TeamMatchStats(
        possession: 60,
        shots: 10,
        shotsOnTarget: 4,
        xg: 1.5,
        fouls: 8,
        yellowCards: 2,
        redCards: 0,
        offside: 2,
        corners: 6,
      ),
      away: TeamMatchStats(
        possession: 40,
        shots: 6,
        shotsOnTarget: 2,
        xg: 0.8,
        fouls: 10,
        yellowCards: 0,
        redCards: 1,
        offside: 1,
        corners: 3,
      ),
    ),
    playedAt: DateTime.now(),
  );

  group('liveStatsAt', () {
    test('at minute 0, count stats are zero but possession is unchanged', () {
      final stats = liveStatsAt(result, 0);

      expect(stats.home.shots, 0);
      expect(stats.away.shots, 0);
      expect(stats.home.possession, 60);
      expect(stats.away.possession, 40);
    });

    test('at minute 90, matches the final stats exactly (except cards, which are recomputed but equal)', () {
      final stats = liveStatsAt(result, 90);

      expect(stats.home.shots, result.stats.home.shots);
      expect(stats.home.shotsOnTarget, result.stats.home.shotsOnTarget);
      expect(stats.home.xg, result.stats.home.xg);
      expect(stats.away.corners, result.stats.away.corners);
    });

    test('card counts reflect only events revealed by the given minute', () {
      final beforeFirstCard = liveStatsAt(result, 10);
      expect(beforeFirstCard.home.yellowCards, 0);

      final afterFirstCard = liveStatsAt(result, 35);
      expect(afterFirstCard.home.yellowCards, 1);

      final afterAllCards = liveStatsAt(result, 90);
      expect(afterAllCards.home.yellowCards, 2);
      expect(afterAllCards.away.redCards, 1);
    });

    test('count stats grow monotonically with the minute', () {
      final at30 = liveStatsAt(result, 30);
      final at60 = liveStatsAt(result, 60);
      final at90 = liveStatsAt(result, 90);

      expect(at60.home.shots, greaterThanOrEqualTo(at30.home.shots));
      expect(at90.home.shots, greaterThanOrEqualTo(at60.home.shots));
    });
  });
}
