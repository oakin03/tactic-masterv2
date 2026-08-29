// EN: Unit tests for the Player domain model's Firestore round-trip
//     (fromFirestore/toFirestoreMap) and the PlayerPosition code mapping.
// TR: Player domain modelinin Firestore gidiş-dönüşü (fromFirestore/
//     toFirestoreMap) ve PlayerPosition kod eşlemesi için birim testleri.
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/player/domain/models/player.dart';
import 'package:tactic_master/features/player/domain/models/player_attributes.dart';
import 'package:tactic_master/features/player/domain/models/player_position.dart';

void main() {
  group('PlayerPosition', () {
    test('fromCode resolves every declared position by its short code', () {
      for (final position in PlayerPosition.values) {
        expect(PlayerPosition.fromCode(position.code), position);
      }
    });

    test('fromCode throws on an unknown code', () {
      expect(() => PlayerPosition.fromCode('XX'), throwsArgumentError);
    });
  });

  group('Player Firestore mapping', () {
    test('fromFirestore(toFirestoreMap()) round-trips all fields', () {
      const original = Player(
        id: 'p1',
        name: 'Emre Yildiz',
        position: PlayerPosition.striker,
        overallRating: 62,
        age: 24,
        stamina: 70,
        potential: 75,
        level: 1,
        acquiredFromPackId: 'pack_3',
      );

      final restored =
          Player.fromFirestore(original.id, original.toFirestoreMap());

      expect(restored, original);
    });

    test('career stats default to 0 and round-trip through Firestore (Faz 12)', () {
      const withoutCareerData = Player(
        id: 'p3',
        name: 'Legacy Player',
        position: PlayerPosition.centerBack,
        overallRating: 58,
        age: 22,
        stamina: 68,
        potential: 65,
        level: 1,
      );
      expect(withoutCareerData.careerAppearances, 0);
      expect(withoutCareerData.careerGoals, 0);

      // EN/TR: A pre-Faz-12 Firestore document has no career* keys at all.
      final legacyMap = withoutCareerData.toFirestoreMap()
        ..remove('careerAppearances')
        ..remove('careerGoals')
        ..remove('careerYellowCards')
        ..remove('careerRedCards');
      final restoredLegacy = Player.fromFirestore('p3', legacyMap);
      expect(restoredLegacy.careerAppearances, 0);
      expect(restoredLegacy.careerRedCards, 0);

      const withCareerData = Player(
        id: 'p4',
        name: 'Veteran Player',
        position: PlayerPosition.striker,
        overallRating: 70,
        age: 29,
        stamina: 72,
        potential: 70,
        level: 3,
        careerAppearances: 42,
        careerGoals: 17,
        careerYellowCards: 5,
        careerRedCards: 1,
      );
      final restored = Player.fromFirestore('p4', withCareerData.toFirestoreMap());
      expect(restored, withCareerData);
    });

    test('acquiredFromPackId is null for a starter-squad player', () {
      const player = Player(
        id: 'p2',
        name: 'Kerem Kaya',
        position: PlayerPosition.goalkeeper,
        overallRating: 60,
        age: 20,
        stamina: 65,
        potential: 70,
        level: 1,
      );

      final map = player.toFirestoreMap();
      expect(map['acquiredFromPackId'], isNull);

      final restored = Player.fromFirestore(player.id, map);
      expect(restored.acquiredFromPackId, isNull);
    });

    test('attributes and xp round-trip through Firestore (Faz 18)', () {
      const player = Player(
        id: 'p5',
        name: 'Attribute Test',
        position: PlayerPosition.striker,
        overallRating: 80,
        age: 25,
        stamina: 75,
        potential: 90,
        level: 1,
        xp: 45,
        attributes: PlayerAttributes(
          pace: 88, shotPower: 84, strength: 70, heading: 75, defending: 30,
          dribbling: 82, workRate: 65, aggression: 55, reflexes: 20,
          positioning: 40, saving: 15, jumping: 60, oneOnOnes: 20,
          longPassing: 50, passing: 68, stamina: 78, injuryRisk: 35, heightCm: 182,
        ),
      );

      final restored = Player.fromFirestore(player.id, player.toFirestoreMap());

      expect(restored.xp, 45);
      expect(restored.attributes.pace, 88);
      expect(restored.attributes.heightCm, 182);
    });

    test('a pre-Faz-18 document with no attributes/xp keys falls back to a neutral bundle', () {
      const withoutCareerData = Player(
        id: 'p6',
        name: 'Legacy Player',
        position: PlayerPosition.centerBack,
        overallRating: 58,
        age: 22,
        stamina: 68,
        potential: 65,
        level: 1,
      );
      final legacyMap = withoutCareerData.toFirestoreMap()
        ..remove('attributes')
        ..remove('xp');

      final restored = Player.fromFirestore('p6', legacyMap);

      expect(restored.xp, 0);
      expect(restored.attributes.pace, 50);
    });
  });
}
