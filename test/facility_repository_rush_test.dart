// EN: Unit tests for FacilityRepository.rushWithDiamonds/rushWithAd — split
//     into their own file separate from facility_repository_test.dart's
//     startUpgrade tests (see that file's header comment for why).
// TR: FacilityRepository.rushWithDiamonds/rushWithAd için birim testleri —
//     facility_repository_test.dart'ın startUpgrade testlerinden ayrı,
//     kendi dosyasına bölündü (nedeni için o dosyanın başlık yorumuna
//     bakın).
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/core/time_rush.dart';
import 'package:tactic_master/features/facility/data/facility_repository.dart';
import 'package:tactic_master/features/facility/domain/models/facility_type.dart';

const _clubId = 'club-1';

void main() {
  group('FacilityRepository.rushWithDiamonds', () {
    test('spends diamonds scaled by remaining time and completes the upgrade immediately', () async {
      final firestore = FakeFirebaseFirestore();
      final remaining = const Duration(minutes: 3);
      final completesAt = DateTime.now().add(remaining);
      final expectedCost = diamondsToRush(remaining);
      await firestore.collection('clubs').doc(_clubId).collection('wallet').doc('current').set({
        'diamonds': 100,
        'softCurrency': 0,
      });
      await firestore.collection('clubs').doc(_clubId).collection('facilities').doc('current').set({
        'training_ground': 1,
        'pending': {'training_ground': completesAt.millisecondsSinceEpoch},
      });
      final repository = FacilityRepository(firestore: firestore);

      await repository.rushWithDiamonds(_clubId, FacilityType.trainingGround);

      final wallet = await firestore
          .collection('clubs')
          .doc(_clubId)
          .collection('wallet')
          .doc('current')
          .get();
      expect(wallet.data()!['diamonds'], 100 - expectedCost);

      final facilities = await repository.watchFacilities(_clubId).first;
      expect(facilities.levelOf(FacilityType.trainingGround), 2);
      expect(facilities.isUpgrading(FacilityType.trainingGround), isFalse);
    });

    test('throws FacilityNotUpgradingException if nothing is pending', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('clubs').doc(_clubId).collection('wallet').doc('current').set({
        'diamonds': 100,
        'softCurrency': 0,
      });
      final repository = FacilityRepository(firestore: firestore);

      await expectLater(
        repository.rushWithDiamonds(_clubId, FacilityType.trainingGround),
        throwsA(isA<FacilityNotUpgradingException>()),
      );
    });
  });

  group('FacilityRepository.rushWithAd', () {
    test('completes the upgrade immediately without spending currency', () async {
      final firestore = FakeFirebaseFirestore();
      final completesAt = DateTime.now().add(const Duration(hours: 1));
      await firestore.collection('clubs').doc(_clubId).collection('facilities').doc('current').set({
        'training_ground': 1,
        'pending': {'training_ground': completesAt.millisecondsSinceEpoch},
      });
      final repository = FacilityRepository(firestore: firestore);

      await repository.rushWithAd(_clubId, FacilityType.trainingGround);

      final facilities = await repository.watchFacilities(_clubId).first;
      expect(facilities.levelOf(FacilityType.trainingGround), 2);
      expect(facilities.isUpgrading(FacilityType.trainingGround), isFalse);
    });
  });
}
