// EN: Unit tests for DailyRewardRepository (Faz 18). Uses fake_cloud_firestore
//     instead of a real Firebase backend.
// TR: DailyRewardRepository için birim testleri (Faz 18). Gerçek bir
//     Firebase backend yerine fake_cloud_firestore kullanır.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/daily_reward/data/daily_reward_repository.dart';
import 'package:tactic_master/features/daily_reward/domain/daily_reward_catalog.dart';

const _clubId = 'club-1';

void main() {
  group('DailyRewardRepository.claim', () {
    test('day 1 credits currency and advances the streak to day 1', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = DailyRewardRepository(firestore: firestore);

      final entry = await repository.claim(_clubId);

      expect(entry, dailyRewardCatalog[0]);
      final state = await repository.watchState(_clubId).first;
      expect(state.streakDay, 1);
      expect(state.canClaimToday, isFalse);
    });

    test('throws DailyRewardAlreadyClaimedException on a second claim the same day', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = DailyRewardRepository(firestore: firestore);
      await repository.claim(_clubId);

      await expectLater(
        repository.claim(_clubId),
        throwsA(isA<DailyRewardAlreadyClaimedException>()),
      );
    });

    test('the final cycle day grants a player pack instead of currency', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = DailyRewardRepository(firestore: firestore);

      // EN/TR: Seed the state as if days 1-4 were already claimed
      // yesterday, so today's claim lands on day 5 (the pack day).
      await firestore.collection('clubs').doc(_clubId).collection('dailyReward').doc('current').set({
        'lastClaimedDate': DateTime.now().subtract(const Duration(days: 1)).millisecondsSinceEpoch,
        'streakDay': 4,
      });

      final entry = await repository.claim(_clubId);

      expect(entry.isPack, isTrue);
      final playersSnapshot = await firestore.collection('clubs').doc(_clubId).collection('players').get();
      expect(playersSnapshot.docs.length, 1);
    });
  });
}
