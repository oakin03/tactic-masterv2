// EN: Unit tests for the Faz 18 player growth/xp system — the fix for the
//     reported bug that a freshly-generated player's rating never moved for
//     the rest of the game.
// TR: Faz 18 oyuncu gelişim/xp sistemi için birim testleri — yeni üretilmiş
//     bir oyuncunun ratinginin oyunun geri kalanında hiç değişmemesi
//     bildirilen hatasının düzeltmesi.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/player/domain/models/player.dart';
import 'package:tactic_master/features/player/domain/models/player_position.dart';
import 'package:tactic_master/features/player/domain/player_growth.dart';

Player _player({required int overallRating, required int potential, int xp = 0}) {
  return Player(
    id: 'p1',
    name: 'Test Player',
    position: PlayerPosition.striker,
    overallRating: overallRating,
    age: 22,
    stamina: 70,
    potential: potential,
    level: 1,
    xp: xp,
  );
}

void main() {
  group('applyXp', () {
    test('accumulates xp below the growth threshold without changing rating', () {
      final player = _player(overallRating: 60, potential: 90);
      final result = applyXp(player, 40, Random(1));

      expect(result.player.xp, 40);
      expect(result.player.overallRating, 60);
      expect(result.improved, isFalse);
    });

    test('never raises overallRating past potential even after many threshold crossings', () {
      var player = _player(overallRating: 89, potential: 90);
      final random = Random(7);
      for (var i = 0; i < 50; i++) {
        player = applyXp(player, xpPerGrowthCheck, random).player;
      }

      expect(player.overallRating, lessThanOrEqualTo(90));
    });

    test('a maxed-out player keeps banking xp but never grows further', () {
      final player = _player(overallRating: 90, potential: 90);
      final result = applyXp(player, xpPerGrowthCheck * 3, Random(3));

      expect(result.player.overallRating, 90);
      expect(result.improved, isFalse);
    });

    test('growth is probabilistic, not guaranteed, across many identical rolls', () {
      var improvedCount = 0;
      const trials = 200;
      for (var seed = 0; seed < trials; seed++) {
        final player = _player(overallRating: 50, potential: 99);
        final result = applyXp(player, xpPerGrowthCheck, Random(seed));
        if (result.improved) improvedCount++;
      }

      // EN/TR: growthChance is 0.35 — over 200 trials this should land
      // somewhere well short of "always" and well above "never".
      expect(improvedCount, greaterThan(0));
      expect(improvedCount, lessThan(trials));
    });
  });
}
