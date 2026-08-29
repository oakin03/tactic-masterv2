// EN: Unit tests for the Faz 18 position-appropriate attribute generator —
//     verifies strikers roll better shooting than defending (and vice
//     versa for center-backs), and that goalkeepers land in the goalkeeper-
//     relevant range rather than the outfield one.
// TR: Faz 18 mevkiye uygun özellik üreticisi için birim testleri — forvetlerin
//     savunmadan daha iyi şut ürettiğini (ve stoperler için tersini), ve
//     kalecilerin saha oyuncusu aralığı yerine kaleci-alakalı aralığa
//     düştüğünü doğrular.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/player/domain/models/player_position.dart';
import 'package:tactic_master/features/player/domain/player_attribute_generator.dart';

void main() {
  group('generateAttributes', () {
    test('a striker averages higher shotPower than defending across many rolls', () {
      var totalShotPower = 0;
      var totalDefending = 0;
      const trials = 100;
      for (var seed = 0; seed < trials; seed++) {
        final attrs = generateAttributes(position: PlayerPosition.striker, overallRating: 75, random: Random(seed));
        totalShotPower += attrs.shotPower;
        totalDefending += attrs.defending;
      }

      expect(totalShotPower / trials, greaterThan(totalDefending / trials));
    });

    test('a center-back averages higher defending than shotPower across many rolls', () {
      var totalShotPower = 0;
      var totalDefending = 0;
      const trials = 100;
      for (var seed = 0; seed < trials; seed++) {
        final attrs =
            generateAttributes(position: PlayerPosition.centerBack, overallRating: 75, random: Random(seed));
        totalShotPower += attrs.shotPower;
        totalDefending += attrs.defending;
      }

      expect(totalDefending / trials, greaterThan(totalShotPower / trials));
    });

    test('a goalkeeper rolls meaningfully high reflexes/saving, unlike an outfield player', () {
      final gkAttrs = generateAttributes(position: PlayerPosition.goalkeeper, overallRating: 80, random: Random(1));
      final strikerAttrs = generateAttributes(position: PlayerPosition.striker, overallRating: 80, random: Random(1));

      expect(gkAttrs.reflexes, greaterThan(strikerAttrs.reflexes));
      expect(gkAttrs.saving, greaterThan(strikerAttrs.saving));
    });

    test('all attributes stay within the [1, 99] range', () {
      for (final position in PlayerPosition.values) {
        for (final rating in [30, 60, 90, 99]) {
          final attrs = generateAttributes(position: position, overallRating: rating, random: Random(rating));
          for (final value in [
            attrs.pace, attrs.shotPower, attrs.strength, attrs.heading, attrs.defending,
            attrs.dribbling, attrs.workRate, attrs.aggression, attrs.reflexes, attrs.positioning,
            attrs.saving, attrs.jumping, attrs.oneOnOnes, attrs.longPassing, attrs.passing,
            attrs.stamina, attrs.injuryRisk,
          ]) {
            expect(value, inInclusiveRange(1, 99));
          }
          expect(attrs.heightCm, greaterThan(150));
        }
      }
    });
  });
}
