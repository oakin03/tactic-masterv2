// EN: Unit tests for the placeholder condition (fatigue) math (project doc
//     section 3.2): condition decreases over time, more slowly for younger
//     players and players with higher stamina.
// TR: Yer tutucu kondisyon (yorgunluk) matematiği için birim testleri
//     (proje dokümanı bölüm 3.2): kondisyon zamanla azalır, genç
//     oyuncularda ve dayanıklılığı yüksek oyuncularda daha yavaş azalır.
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/match/domain/condition_calculator.dart';

void main() {
  group('conditionAt', () {
    test('starts at 100 at minute 0', () {
      expect(conditionAt(minute: 0, age: 25, stamina: 70), 100);
    });

    test('decreases as minutes pass', () {
      final early = conditionAt(minute: 10, age: 25, stamina: 70);
      final late = conditionAt(minute: 80, age: 25, stamina: 70);
      expect(late, lessThan(early));
    });

    test('never drops below the floor', () {
      final condition = conditionAt(minute: 90, age: 35, stamina: 30);
      expect(condition, greaterThanOrEqualTo(20));
    });

    test('higher stamina decays more slowly than lower stamina', () {
      final highStamina = conditionAt(minute: 60, age: 25, stamina: 95);
      final lowStamina = conditionAt(minute: 60, age: 25, stamina: 30);
      expect(highStamina, greaterThan(lowStamina));
    });

    test('younger players decay more slowly than older players', () {
      final young = conditionAt(minute: 60, age: 19, stamina: 70);
      final old = conditionAt(minute: 60, age: 34, stamina: 70);
      expect(young, greaterThan(old));
    });
  });
}
