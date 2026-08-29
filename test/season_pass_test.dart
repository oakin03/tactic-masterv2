// EN: Unit tests for the SeasonPass domain model and the season_pass_catalog
//     pure helpers (Faz 14): tier math and the Firestore round-trip.
// TR: SeasonPass domain modeli ve season_pass_catalog saf yardımcıları için
//     birim testleri (Faz 14): kademe matematiği ve Firestore gidiş-dönüşü.
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/season_pass/domain/models/season_pass.dart';
import 'package:tactic_master/features/season_pass/domain/season_pass_catalog.dart';

void main() {
  group('tierAtXp', () {
    test('is 0 below the first tier threshold', () {
      expect(tierAtXp(0), 0);
      expect(tierAtXp(xpPerTier - 1), 0);
    });

    test('advances one tier per xpPerTier', () {
      expect(tierAtXp(xpPerTier), 1);
      expect(tierAtXp(xpPerTier * 3), 3);
    });

    test('clamps at maxSeasonPassTier no matter how much xp is earned', () {
      expect(tierAtXp(xpPerTier * (maxSeasonPassTier + 50)), maxSeasonPassTier);
    });
  });

  group('reward scaling', () {
    test('premium reward is always richer than the free reward at the same tier', () {
      for (var tier = 1; tier <= maxSeasonPassTier; tier++) {
        expect(premiumRewardSoftCurrency(tier), greaterThan(freeRewardSoftCurrency(tier)));
      }
    });
  });

  group('SeasonPass.initial', () {
    test('starts at tier 0, no claims, premium locked', () {
      const pass = SeasonPass.initial();
      expect(pass.xp, 0);
      expect(pass.premiumUnlocked, isFalse);
      expect(pass.claimedFreeTiers, isEmpty);
      expect(pass.claimedPremiumTiers, isEmpty);
      expect(pass.seasonId, currentSeasonPassId);
    });
  });

  group('SeasonPass Firestore mapping', () {
    test('fromFirestore(null) is the initial pass', () {
      final restored = SeasonPass.fromFirestore(null);
      expect(restored.xp, 0);
      expect(restored.premiumUnlocked, isFalse);
    });

    test('fromFirestore(toFirestoreMap()) round-trips all fields', () {
      const original = SeasonPass(
        seasonId: 'season_1',
        xp: 350,
        premiumUnlocked: true,
        claimedFreeTiers: {1, 2, 3},
        claimedPremiumTiers: {1},
      );

      final restored = SeasonPass.fromFirestore(original.toFirestoreMap());

      expect(restored.seasonId, original.seasonId);
      expect(restored.xp, original.xp);
      expect(restored.premiumUnlocked, original.premiumUnlocked);
      expect(restored.claimedFreeTiers, original.claimedFreeTiers);
      expect(restored.claimedPremiumTiers, original.claimedPremiumTiers);
    });

    test('a document missing claimedTiers keys defaults them to empty sets', () {
      final restored = SeasonPass.fromFirestore({'xp': 50});
      expect(restored.claimedFreeTiers, isEmpty);
      expect(restored.claimedPremiumTiers, isEmpty);
    });
  });
}
