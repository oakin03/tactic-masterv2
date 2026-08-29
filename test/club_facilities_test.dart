// EN: Unit tests for the ClubFacilities domain model (Faz 13): default
//     levels, cost scaling, and the Firestore round-trip.
// TR: ClubFacilities domain modeli için birim testleri (Faz 13): varsayılan
//     seviyeler, maliyet ölçeklendirmesi ve Firestore gidiş-dönüşü.
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/facility/domain/models/club_facilities.dart';
import 'package:tactic_master/features/facility/domain/models/facility_type.dart';

void main() {
  group('ClubFacilities.initial', () {
    test('every facility starts at level 1', () {
      const facilities = ClubFacilities.initial();
      for (final type in FacilityType.values) {
        expect(facilities.levelOf(type), 1);
      }
    });
  });

  group('ClubFacilities.costToUpgrade', () {
    test('scales with the current level', () {
      const facilities = ClubFacilities.initial();
      expect(
        facilities.costToUpgrade(FacilityType.trainingGround),
        FacilityType.trainingGround.baseCost * 1,
      );

      final leveledUp = facilities.withLevel(FacilityType.trainingGround, 3);
      expect(
        leveledUp.costToUpgrade(FacilityType.trainingGround),
        FacilityType.trainingGround.baseCost * 3,
      );
    });

    test('is null once a facility is at maxFacilityLevel', () {
      final maxed = const ClubFacilities.initial()
          .withLevel(FacilityType.stadium, maxFacilityLevel);
      expect(maxed.costToUpgrade(FacilityType.stadium), isNull);
      expect(maxed.canUpgrade(FacilityType.stadium), isFalse);
    });
  });

  group('ClubFacilities Firestore mapping', () {
    test('fromFirestore(null) defaults every facility to level 1', () {
      final facilities = ClubFacilities.fromFirestore(null);
      for (final type in FacilityType.values) {
        expect(facilities.levelOf(type), 1);
      }
    });

    test('fromFirestore(toFirestoreMap()) round-trips all levels', () {
      final original = const ClubFacilities.initial()
          .withLevel(FacilityType.youthAcademy, 4)
          .withLevel(FacilityType.medicalCenter, 2);

      final restored = ClubFacilities.fromFirestore(original.toFirestoreMap());

      for (final type in FacilityType.values) {
        expect(restored.levelOf(type), original.levelOf(type));
      }
    });

    test('a document missing some keys defaults those facilities to level 1', () {
      final restored = ClubFacilities.fromFirestore({'stadium': 3});
      expect(restored.levelOf(FacilityType.stadium), 3);
      expect(restored.levelOf(FacilityType.trainingGround), 1);
    });
  });
}
