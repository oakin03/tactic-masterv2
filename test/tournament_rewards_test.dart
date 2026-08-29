// EN: Unit tests for the Faz 19 online tournament's reward struct/roll
//     (lib/features/tournament/domain/tournament_rewards.dart) and
//     eligibility gate (tournament_eligibility.dart).
// TR: Faz 19 online turnuvasının ödül struct'ı/zarı
//     (lib/features/tournament/domain/tournament_rewards.dart) ve uygunluk
//     kapısı (tournament_eligibility.dart) için birim testleri.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/club/domain/models/league_type.dart';
import 'package:tactic_master/features/tournament/domain/tournament_eligibility.dart';
import 'package:tactic_master/features/tournament/domain/tournament_rewards.dart';

void main() {
  group('isEligibleForTournament', () {
    test('only Platinum is eligible today', () {
      expect(isEligibleForTournament(LeagueType.bronze), isFalse);
      expect(isEligibleForTournament(LeagueType.silver), isFalse);
      expect(isEligibleForTournament(LeagueType.gold), isFalse);
      expect(isEligibleForTournament(LeagueType.platinum), isTrue);
    });
  });

  group('tournamentRewardFor', () {
    test('the winner reward is strictly bigger than the runner-up reward', () {
      final winner = tournamentRewardFor(isWinner: true);
      final runnerUp = tournamentRewardFor(isWinner: false);

      expect(winner.diamonds, greaterThan(runnerUp.diamonds));
      expect(winner.softCurrency, greaterThan(runnerUp.softCurrency));
      expect(winner.packPlayerCount, greaterThan(runnerUp.packPlayerCount));
    });

    test('rating bands are sane (min <= max, both in the 1-99 scale)', () {
      for (final reward in [tournamentRewardFor(isWinner: true), tournamentRewardFor(isWinner: false)]) {
        expect(reward.minPlayerRating, lessThanOrEqualTo(reward.maxPlayerRating));
        expect(reward.minPlayerRating, greaterThan(0));
        expect(reward.maxPlayerRating, lessThanOrEqualTo(99));
      }
    });
  });

  group('rollTournamentRewardPlayer', () {
    test('rolls a player whose overallRating stays within the reward band', () {
      final reward = tournamentRewardFor(isWinner: true);
      final random = Random(42);
      for (var i = 0; i < 50; i++) {
        final player = rollTournamentRewardPlayer(reward, random);
        expect(player.overallRating, greaterThanOrEqualTo(reward.minPlayerRating));
        expect(player.overallRating, lessThanOrEqualTo(reward.maxPlayerRating));
        expect(player.potential, greaterThanOrEqualTo(player.overallRating));
        expect(player.name, isNotEmpty);
      }
    });
  });
}
