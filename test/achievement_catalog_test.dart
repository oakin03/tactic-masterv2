// EN: Unit tests for achievement_catalog.dart's static data — every
//     category's tiers are declared in ascending target order (the screen
//     relies on this to render low-to-high without re-sorting, see
//     achievementsForCategory's header) and every achievement id is unique
//     (ids are the persistence key in AchievementProgress.
//     claimedAchievementIds, so a duplicate would silently merge two
//     different tiers' claimed state).
// TR: achievement_catalog.dart'ın statik verisi için birim testleri: her
//     kategorinin kademeleri artan hedef sırasında bildirilmiş (ekran, bunu
//     yeniden sıralamadan düşükten yükseğe render etmek için buna güvenir,
//     bkz. achievementsForCategory'nin başlığı) ve her başarı id'si benzersiz
//     (id'ler AchievementProgress.claimedAchievementIds'teki kalıcılık
//     anahtarıdır, bu yüzden bir kopya sessizce iki farklı kademenin talep
//     durumunu birleştirir).
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/achievements/domain/achievement_catalog.dart';
import 'package:tactic_master/features/achievements/domain/models/achievement.dart';

void main() {
  group('achievementCatalog', () {
    test('every achievement id is unique', () {
      final ids = achievementCatalog.map((a) => a.id).toList();
      expect(ids.toSet().length, ids.length);
    });

    test('every category has its tiers declared in ascending target order', () {
      for (final category in AchievementCategory.values) {
        final tiers = achievementsForCategory(category);
        expect(tiers, isNotEmpty, reason: '$category should have at least one tier');
        for (var i = 1; i < tiers.length; i++) {
          expect(
            tiers[i].target,
            greaterThan(tiers[i - 1].target),
            reason: '$category tiers must strictly increase',
          );
        }
      }
    });

    test('diamond rewards scale up with tier difficulty within each category', () {
      for (final category in AchievementCategory.values) {
        final tiers = achievementsForCategory(category);
        for (var i = 1; i < tiers.length; i++) {
          expect(
            tiers[i].diamondReward,
            greaterThan(tiers[i - 1].diamondReward),
            reason: '$category rewards must strictly increase with target',
          );
        }
      }
    });

    test('covers all five required categories with multiple tiers each', () {
      for (final category in AchievementCategory.values) {
        expect(achievementsForCategory(category).length, greaterThanOrEqualTo(4));
      }
    });
  });

  group('achievementById', () {
    test('returns the matching achievement', () {
      final achievement = achievementById('goals_10');
      expect(achievement.category, AchievementCategory.goals);
      expect(achievement.target, 10);
    });

    test('throws for an unknown id', () {
      expect(() => achievementById('not_a_real_id'), throwsArgumentError);
    });
  });
}
