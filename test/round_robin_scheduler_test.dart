// EN: Unit tests for the pure double round-robin scheduler (Faz 11 — 16
//     teams, 30 rounds, project doc "her takımla 2 maç, biri ev biri
//     deplasman").
// TR: Saf çift devreli round-robin fikstür üretici için birim testleri
//     (Faz 11 — 16 takım, 30 tur, proje dokümanı "her takımla 2 maç, biri
//     ev biri deplasman").
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/club/domain/round_robin_scheduler.dart';

void main() {
  final teams = List.generate(16, (i) => 'Team$i');

  group('generateDoubleRoundRobin', () {
    test('produces 2*(n-1) rounds for 16 teams', () {
      final rounds = generateDoubleRoundRobin(teams);
      expect(rounds.length, 30);
    });

    test('every round has exactly n/2 fixtures covering all teams once', () {
      final rounds = generateDoubleRoundRobin(teams);
      for (final round in rounds) {
        expect(round.length, 8);
        final involved = round.expand((f) => [f.home, f.away]).toSet();
        expect(involved.length, 16);
        expect(involved, teams.toSet());
      }
    });

    test('every team plays every other team exactly twice — once home, once away', () {
      final rounds = generateDoubleRoundRobin(teams);
      final allFixtures = rounds.expand((r) => r).toList();

      for (final teamA in teams) {
        for (final teamB in teams) {
          if (teamA == teamB) continue;
          final homeCount = allFixtures.where((f) => f.home == teamA && f.away == teamB).length;
          expect(homeCount, 1, reason: '$teamA vs $teamB at home should occur exactly once');
        }
      }
    });

    test('each team plays exactly 30 matches total', () {
      final rounds = generateDoubleRoundRobin(teams);
      final allFixtures = rounds.expand((r) => r).toList();
      for (final team in teams) {
        final count = allFixtures.where((f) => f.home == team || f.away == team).length;
        expect(count, 30);
      }
    });
  });
}
