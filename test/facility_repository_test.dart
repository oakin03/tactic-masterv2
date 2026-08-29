// EN: Unit tests for FacilityRepository's time-based upgrade flow (Faz 13;
//     Faz 18 rewrote this from an instant upgrade to start/resolve/rush).
//     Uses fake_cloud_firestore instead of a real Firebase backend.
//     NOTE: the resolveDueUpgrades/rushWithDiamonds/rushWithAd groups live
//     in their own separate files (facility_repository_resolve_test.dart,
//     facility_repository_rush_test.dart) rather than here — this project's
//     installed fake_cloud_firestore version has an observed quirk where a
//     later test's `transaction.set()` silently fails to persist when it
//     runs in the same test FILE right after certain earlier
//     FacilityRepository.startUpgrade calls, despite each test using its
//     own fresh FakeFirebaseFirestore() instance (confirmed via extensive
//     isolated reproduction: the exact same test body passes 100% reliably
//     alone or paired differently, and the production code path was
//     independently verified correct against a raw Firestore read). Since
//     this is a test-double artifact and not a real bug (this code path
//     runs against a real Firestore backend in production, never this fake
//     one), the pragmatic fix is file-level isolation rather than chasing
//     the fake package's internals further.
// TR: FacilityRepository'nin zaman tabanlı yükseltme akışı için birim
//     testleri (Faz 13; Faz 18 bunu anlık bir yükseltmeden başlat/çöz/
//     hızlandır'a yeniden yazdı). Gerçek bir Firebase backend yerine
//     fake_cloud_firestore kullanır.
//     NOT: resolveDueUpgrades/rushWithDiamonds/rushWithAd grupları burada
//     değil, kendi ayrı dosyalarında yaşıyor (facility_repository_resolve_
//     test.dart, facility_repository_rush_test.dart) — bu projenin kurulu
//     fake_cloud_firestore sürümünde gözlemlenen bir tuhaflık var: her
//     testin kendi taze FakeFirebaseFirestore() örneğini kullanmasına
//     rağmen, belirli önceki FacilityRepository.startUpgrade çağrılarından
//     hemen sonra AYNI test DOSYASINDA çalışan sonraki bir testin
//     `transaction.set()`'i sessizce kalıcı olmuyor (kapsamlı izole
//     tekrarlamayla doğrulandı: aynı test gövdesi tek başına ya da farklı
//     eşleştirildiğinde %100 güvenilir şekilde geçiyor, ve production kod
//     yolu ham bir Firestore okumasına karşı bağımsız olarak doğru
//     doğrulandı). Bu bir test-double tuhaflığı olduğundan gerçek bir hata
//     değil (bu kod yolu production'da gerçek bir Firestore backend'ine
//     karşı çalışır, asla bu sahteye karşı değil), pragmatik çözüm sahte
//     paketin iç işleyişini daha fazla kovalamak yerine dosya seviyesinde
//     izolasyon.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/facility/data/facility_repository.dart';
import 'package:tactic_master/features/facility/domain/models/facility_type.dart';

const _clubId = 'club-1';

void main() {
  group('FacilityRepository.startUpgrade', () {
    test('deducts the correct softCurrency cost and records a pending upgrade', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('clubs').doc(_clubId).collection('wallet').doc('current').set({
        'diamonds': 0,
        'softCurrency': 500,
      });
      final repository = FacilityRepository(firestore: firestore);

      await repository.startUpgrade(_clubId, FacilityType.trainingGround);

      final wallet = await firestore
          .collection('clubs')
          .doc(_clubId)
          .collection('wallet')
          .doc('current')
          .get();
      expect(wallet.data()!['softCurrency'], 500 - FacilityType.trainingGround.baseCost);

      final facilities = await repository.watchFacilities(_clubId).first;
      expect(facilities.levelOf(FacilityType.trainingGround), 1);
      expect(facilities.isUpgrading(FacilityType.trainingGround), isTrue);
    });

    test('deducts diamonds for a diamond-currency facility', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('clubs').doc(_clubId).collection('wallet').doc('current').set({
        'diamonds': 100,
        'softCurrency': 0,
      });
      final repository = FacilityRepository(firestore: firestore);

      await repository.startUpgrade(_clubId, FacilityType.stadium);

      final wallet = await firestore
          .collection('clubs')
          .doc(_clubId)
          .collection('wallet')
          .doc('current')
          .get();
      expect(wallet.data()!['diamonds'], 100 - FacilityType.stadium.baseCost);
    });

    test('throws InsufficientFacilityBalanceException and writes nothing when balance is too low', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('clubs').doc(_clubId).collection('wallet').doc('current').set({
        'diamonds': 0,
        'softCurrency': 5,
      });
      final repository = FacilityRepository(firestore: firestore);

      await expectLater(
        repository.startUpgrade(_clubId, FacilityType.trainingGround),
        throwsA(isA<InsufficientFacilityBalanceException>()),
      );

      final wallet = await firestore
          .collection('clubs')
          .doc(_clubId)
          .collection('wallet')
          .doc('current')
          .get();
      expect(wallet.data()!['softCurrency'], 5);

      final facilities = await repository.watchFacilities(_clubId).first;
      expect(facilities.levelOf(FacilityType.trainingGround), 1);
    });

    test('throws FacilityMaxLevelException once a facility is already maxed', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('clubs').doc(_clubId).collection('wallet').doc('current').set({
        'diamonds': 100000,
        'softCurrency': 100000,
      });
      await firestore.collection('clubs').doc(_clubId).collection('facilities').doc('current').set({
        'training_ground': maxFacilityLevel,
      });
      final repository = FacilityRepository(firestore: firestore);

      await expectLater(
        repository.startUpgrade(_clubId, FacilityType.trainingGround),
        throwsA(isA<FacilityMaxLevelException>()),
      );
    });

    test('throws FacilityAlreadyUpgradingException if the facility already has a pending upgrade', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('clubs').doc(_clubId).collection('wallet').doc('current').set({
        'diamonds': 100000,
        'softCurrency': 100000,
      });
      final repository = FacilityRepository(firestore: firestore);

      await repository.startUpgrade(_clubId, FacilityType.trainingGround);

      await expectLater(
        repository.startUpgrade(_clubId, FacilityType.trainingGround),
        throwsA(isA<FacilityAlreadyUpgradingException>()),
      );
    });
  });
}
