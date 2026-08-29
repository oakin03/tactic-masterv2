// EN: Unit tests for the Faz 18 league placement reward table.
// TR: Faz 18 lig sıralama ödülü tablosu için birim testleri.
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/club/domain/league_rewards.dart';
import 'package:tactic_master/features/club/domain/models/league_type.dart';

void main() {
  group('leaguePlacementReward', () {
    test('returns null outside the top 2', () {
      expect(leaguePlacementReward(leagueType: LeagueType.bronze, rank: 2), isNull);
      expect(leaguePlacementReward(leagueType: LeagueType.bronze, rank: 15), isNull);
    });

    test('1st place always gives more than 2nd place, within the same league type', () {
      for (final type in LeagueType.values) {
        final first = leaguePlacementReward(leagueType: type, rank: 0)!;
        final second = leaguePlacementReward(leagueType: type, rank: 1)!;

        expect(first.diamonds, greaterThan(second.diamonds));
        expect(first.softCurrency, greaterThan(second.softCurrency));
        expect(first.packPlayerCount, greaterThanOrEqualTo(second.packPlayerCount));
      }
    });

    test('a higher league type pays more than a lower one for the same placement', () {
      final bronzeFirst = leaguePlacementReward(leagueType: LeagueType.bronze, rank: 0)!;
      final platinumFirst = leaguePlacementReward(leagueType: LeagueType.platinum, rank: 0)!;

      expect(platinumFirst.diamonds, greaterThan(bronzeFirst.diamonds));
      expect(platinumFirst.softCurrency, greaterThan(bronzeFirst.softCurrency));
    });

    test('every placement reward grants at least one pack player', () {
      for (final type in LeagueType.values) {
        expect(leaguePlacementReward(leagueType: type, rank: 0)!.packPlayerCount, greaterThan(0));
        expect(leaguePlacementReward(leagueType: type, rank: 1)!.packPlayerCount, greaterThan(0));
      }
    });
  });
}
