// EN: Unit tests for SeasonPassRepository (Faz 14): xp accrual and the
//     transactional tier-claim flow (both free and premium tracks). Uses
//     fake_cloud_firestore instead of a real Firebase backend.
// TR: SeasonPassRepository için birim testleri (Faz 14): xp birikimi ve
//     transactional kademe talep akışı (hem ücretsiz hem premium hat).
//     Gerçek bir Firebase backend yerine fake_cloud_firestore kullanır.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/season_pass/data/season_pass_repository.dart';
import 'package:tactic_master/features/season_pass/domain/season_pass_catalog.dart';

const _clubId = 'club-1';

void main() {
  group('SeasonPassRepository.addXp', () {
    test('accumulates xp across multiple calls', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = SeasonPassRepository(firestore: firestore);

      await repository.addXp(_clubId, seasonPassXpWin);
      await repository.addXp(_clubId, seasonPassXpDraw);

      final pass = await repository.watchSeasonPass(_clubId).first;
      expect(pass.xp, seasonPassXpWin + seasonPassXpDraw);
    });
  });

  group('SeasonPassRepository.claimFreeTierReward', () {
    test('credits softCurrency and marks the tier claimed once xp reaches it', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = SeasonPassRepository(firestore: firestore);
      await repository.addXp(_clubId, xpPerTier * 2);

      await repository.claimFreeTierReward(_clubId, 1);

      final wallet = await firestore
          .collection('clubs')
          .doc(_clubId)
          .collection('wallet')
          .doc('current')
          .get();
      expect(wallet.data()!['softCurrency'], freeRewardSoftCurrency(1));

      final pass = await repository.watchSeasonPass(_clubId).first;
      expect(pass.claimedFreeTiers, contains(1));
    });

    test('throws TierNotReachedException when xp has not reached the tier', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = SeasonPassRepository(firestore: firestore);

      await expectLater(
        repository.claimFreeTierReward(_clubId, 5),
        throwsA(isA<TierNotReachedException>()),
      );
    });

    test('throws TierAlreadyClaimedException on a repeat claim', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = SeasonPassRepository(firestore: firestore);
      await repository.addXp(_clubId, xpPerTier);
      await repository.claimFreeTierReward(_clubId, 1);

      await expectLater(
        repository.claimFreeTierReward(_clubId, 1),
        throwsA(isA<TierAlreadyClaimedException>()),
      );
    });
  });

  group('SeasonPassRepository.claimPremiumTierReward', () {
    test(
      'throws PremiumNotUnlockedException when the premium track is locked',
      () async {
        final firestore = FakeFirebaseFirestore();
        final repository = SeasonPassRepository(firestore: firestore);
        await repository.addXp(_clubId, xpPerTier);

        await expectLater(
          repository.claimPremiumTierReward(_clubId, 1),
          throwsA(isA<PremiumNotUnlockedException>()),
        );
      },
      // EN/TR: Faz 18 — kSeasonPassPremiumFreeForTesting (see
      // season_pass_catalog.dart's header) deliberately makes premium
      // claims succeed for everyone without a real purchase, for the
      // project owner's own testing right now. Skip this specific
      // real-lock assertion while that flag is on; flip it back to false
      // (and remove this skip) before shipping.
      skip: kSeasonPassPremiumFreeForTesting ? 'kSeasonPassPremiumFreeForTesting is on — see header' : false,
    );

    test('claims the premium reward for everyone while kSeasonPassPremiumFreeForTesting is on', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = SeasonPassRepository(firestore: firestore);
      await repository.addXp(_clubId, xpPerTier);

      await repository.claimPremiumTierReward(_clubId, 1);

      final pass = await repository.watchSeasonPass(_clubId).first;
      expect(pass.claimedPremiumTiers, contains(1));
    }, skip: kSeasonPassPremiumFreeForTesting ? false : 'kSeasonPassPremiumFreeForTesting is off — see header');

    test('credits the richer premium reward once unlocked and the tier is reached', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('clubs').doc(_clubId).collection('seasonPass').doc('current').set({
        'premiumUnlocked': true,
      });
      final repository = SeasonPassRepository(firestore: firestore);
      await repository.addXp(_clubId, xpPerTier * 2);

      await repository.claimPremiumTierReward(_clubId, 2);

      final wallet = await firestore
          .collection('clubs')
          .doc(_clubId)
          .collection('wallet')
          .doc('current')
          .get();
      expect(wallet.data()!['softCurrency'], premiumRewardSoftCurrency(2));

      final pass = await repository.watchSeasonPass(_clubId).first;
      expect(pass.claimedPremiumTiers, contains(2));
      // EN/TR: Claiming the premium reward must not also mark the free
      // tier for that same tier claimed — the two tracks are independent.
      expect(pass.claimedFreeTiers, isEmpty);
    });
  });
}
