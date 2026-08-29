// EN: Unit tests for the pure league-progression math (project doc section
//     8.1 — 4 league types, levels 5 down to 1 within each).
// TR: Saf lig ilerleme matematiği için birim testleri (proje dokümanı bölüm
//     8.1 — 4 lig türü, her birinde 5'ten 1'e kadar seviyeler).
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/club/domain/league_progression.dart';
import 'package:tactic_master/features/club/domain/models/league_type.dart';

void main() {
  group('nextLeague', () {
    test('decrements the level within the same type', () {
      expect(nextLeague(LeagueType.bronze, 5), (LeagueType.bronze, 4));
      expect(nextLeague(LeagueType.bronze, 2), (LeagueType.bronze, 1));
    });

    test('advances to the next type at level 5 once level 1 is cleared', () {
      expect(nextLeague(LeagueType.bronze, 1), (LeagueType.silver, 5));
      expect(nextLeague(LeagueType.silver, 1), (LeagueType.gold, 5));
      expect(nextLeague(LeagueType.gold, 1), (LeagueType.platinum, 5));
    });

    test('returns null at the Platinum 1 ceiling', () {
      expect(nextLeague(LeagueType.platinum, 1), isNull);
    });
  });

  group('previousLeague', () {
    test('increments the level within the same type', () {
      expect(previousLeague(LeagueType.silver, 4), (LeagueType.silver, 5));
      expect(previousLeague(LeagueType.silver, 1), (LeagueType.silver, 2));
    });

    test('drops to the previous type at level 1 once level 5 is exceeded', () {
      expect(previousLeague(LeagueType.silver, 5), (LeagueType.bronze, 1));
      expect(previousLeague(LeagueType.gold, 5), (LeagueType.silver, 1));
      expect(previousLeague(LeagueType.platinum, 5), (LeagueType.gold, 1));
    });

    test('returns null at the Bronze 5 floor', () {
      expect(previousLeague(LeagueType.bronze, 5), isNull);
    });

    test('is the exact mirror of nextLeague for every non-boundary case', () {
      for (final type in LeagueType.values) {
        for (var level = 1; level <= 5; level++) {
          final next = nextLeague(type, level);
          if (next == null) continue;
          expect(previousLeague(next.$1, next.$2), (type, level));
        }
      }
    });
  });
}
