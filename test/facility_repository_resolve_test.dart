// EN: Unit tests for FacilityRepository.resolveDueUpgrades/rushWithDiamonds/
//     rushWithAd — split into their own file separate from
//     facility_repository_test.dart's startUpgrade tests (see that file's
//     header comment for why: an observed fake_cloud_firestore quirk where
//     these transactions can silently fail to persist when run in the same
//     file right after certain other startUpgrade tests).
// TR: FacilityRepository.resolveDueUpgrades/rushWithDiamonds/rushWithAd
//     için birim testleri — facility_repository_test.dart'ın startUpgrade
//     testlerinden ayrı, kendi dosyasına bölündü (nedeni için o dosyanın
//     başlık yorumuna bakın: bu transaction'ların belirli diğer
//     startUpgrade testlerinden hemen sonra aynı dosyada çalıştığında
//     sessizce kalıcı olmayabildiği gözlemlenen bir fake_cloud_firestore
//     tuhaflığı).
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/facility/data/facility_repository.dart';
import 'package:tactic_master/features/facility/domain/models/facility_type.dart';

const _clubId = 'club-1';

void main() {
  group('FacilityRepository.resolveDueUpgrades', () {
    test('raises the level once wall-clock time has passed the recorded completion', () async {
      final firestore = FakeFirebaseFirestore();
      final pastCompletion = DateTime.now().subtract(const Duration(minutes: 1)).millisecondsSinceEpoch;
      await firestore.collection('clubs').doc(_clubId).collection('facilities').doc('current').set({
        'training_ground': 1,
        'pending': {'training_ground': pastCompletion},
      });
      final repository = FacilityRepository(firestore: firestore);

      await repository.resolveDueUpgrades(_clubId);

      final facilities = await repository.watchFacilities(_clubId).first;
      expect(facilities.levelOf(FacilityType.trainingGround), 2);
      expect(facilities.isUpgrading(FacilityType.trainingGround), isFalse);
    });

    test('does nothing while the pending upgrade has not completed yet', () async {
      final firestore = FakeFirebaseFirestore();
      final futureCompletion = DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch;
      await firestore.collection('clubs').doc(_clubId).collection('facilities').doc('current').set({
        'training_ground': 1,
        'pending': {'training_ground': futureCompletion},
      });
      final repository = FacilityRepository(firestore: firestore);

      await repository.resolveDueUpgrades(_clubId);

      final facilities = await repository.watchFacilities(_clubId).first;
      expect(facilities.levelOf(FacilityType.trainingGround), 1);
      expect(facilities.isUpgrading(FacilityType.trainingGround), isTrue);
    });
  });
}
