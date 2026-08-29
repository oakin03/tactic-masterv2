// EN: Unit tests for momentum.dart's momentumAt() — the pure, deterministic
//     function driving the live match screen's Faz 12 momentum bar.
// TR: momentum.dart'ın momentumAt() fonksiyonu için birim testleri — canlı
//     maç ekranının Faz 12 momentum barını süren saf, deterministik
//     fonksiyon.
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/match/domain/momentum.dart';

void main() {
  group('momentumAt', () {
    test('is deterministic for the same inputs', () {
      final a = momentumAt(minute: 37, strengthDiff: 8, seed: 123);
      final b = momentumAt(minute: 37, strengthDiff: 8, seed: 123);
      expect(a, b);
    });

    test('stays within [0, 100] across the whole match for a wide range of inputs', () {
      for (final strengthDiff in [-40.0, -10.0, 0.0, 10.0, 40.0]) {
        for (final seed in [1, 2, 3, 42]) {
          for (var minute = 0; minute <= 90; minute++) {
            final value = momentumAt(minute: minute, strengthDiff: strengthDiff, seed: seed);
            expect(value, inInclusiveRange(0, 100));
          }
        }
      }
    });

    test('a much stronger home side has a higher average momentum than a much weaker one', () {
      double averageOver90(double strengthDiff, int seed) {
        var total = 0.0;
        for (var minute = 0; minute <= 90; minute++) {
          total += momentumAt(minute: minute, strengthDiff: strengthDiff, seed: seed);
        }
        return total / 91;
      }

      final strongHomeAverage = averageOver90(35, 7);
      final weakHomeAverage = averageOver90(-35, 7);
      expect(strongHomeAverage, greaterThan(weakHomeAverage));
    });

    test('clamps out-of-range minutes instead of throwing', () {
      expect(() => momentumAt(minute: -5, strengthDiff: 0, seed: 1), returnsNormally);
      expect(() => momentumAt(minute: 200, strengthDiff: 0, seed: 1), returnsNormally);
    });
  });
}
