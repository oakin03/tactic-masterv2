// EN: Unit tests for TrainingRepository (Faz 18 — 4-box training system).
//     Uses fake_cloud_firestore instead of a real Firebase backend.
// TR: TrainingRepository için birim testleri (Faz 18 — 4 kutucuklu antrenman
//     sistemi). Gerçek bir Firebase backend yerine fake_cloud_firestore
//     kullanır.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/player/domain/models/player.dart';
import 'package:tactic_master/features/player/domain/models/player_position.dart';
import 'package:tactic_master/features/training/data/training_repository.dart';

const _clubId = 'club-1';
const _playerId = 'player-1';

Future<void> _seedPlayer(FakeFirebaseFirestore firestore, {int overallRating = 60, int potential = 90}) {
  final player = Player(
    id: _playerId,
    name: 'Test Player',
    position: PlayerPosition.striker,
    overallRating: overallRating,
    age: 22,
    stamina: 70,
    potential: potential,
    level: 1,
  );
  return firestore
      .collection('clubs')
      .doc(_clubId)
      .collection('players')
      .doc(_playerId)
      .set(player.toFirestoreMap());
}

void main() {
  group('TrainingRepository.startTraining', () {
    test('occupies the given slot with the given player', () async {
      final firestore = FakeFirebaseFirestore();
      await _seedPlayer(firestore);
      final repository = TrainingRepository(firestore: firestore);

      await repository.startTraining(_clubId, slotIndex: 0, playerId: _playerId, trainingGroundLevel: 3);

      final training = await repository.watchTraining(_clubId).first;
      expect(training.isOccupied(0), isTrue);
      expect(training.slotAt(0)!.playerId, _playerId);
    });

    test('throws TrainingSlotLockedException for a slot beyond the unlocked count', () async {
      final firestore = FakeFirebaseFirestore();
      await _seedPlayer(firestore);
      final repository = TrainingRepository(firestore: firestore);

      await expectLater(
        repository.startTraining(_clubId, slotIndex: 2, playerId: _playerId, trainingGroundLevel: 1),
        throwsA(isA<TrainingSlotLockedException>()),
      );
    });

    test('throws TrainingSlotOccupiedException if the slot already has a session', () async {
      final firestore = FakeFirebaseFirestore();
      await _seedPlayer(firestore);
      final repository = TrainingRepository(firestore: firestore);
      await repository.startTraining(_clubId, slotIndex: 0, playerId: _playerId, trainingGroundLevel: 3);

      await expectLater(
        repository.startTraining(_clubId, slotIndex: 0, playerId: 'other-player', trainingGroundLevel: 3),
        throwsA(isA<TrainingSlotOccupiedException>()),
      );
    });
  });

  group('TrainingRepository.resolveDueSlots', () {
    test('applies growth xp to the player and clears the slot once the session has elapsed', () async {
      final firestore = FakeFirebaseFirestore();
      await _seedPlayer(firestore);
      // EN/TR: Write the past-due slot directly (bypassing startTraining,
      // which always schedules completesAt in the future) so the session
      // is already elapsed by the time resolveDueSlots runs.
      await firestore.collection('clubs').doc(_clubId).collection('training').doc('current').set({
        'slots': {
          '0': {
            'playerId': _playerId,
            'startedAt': DateTime.now().subtract(const Duration(hours: 2)).millisecondsSinceEpoch,
            'completesAt': DateTime.now().subtract(const Duration(minutes: 1)).millisecondsSinceEpoch,
          },
        },
      });
      final repository = TrainingRepository(firestore: firestore);

      await repository.resolveDueSlots(_clubId, trainingGroundLevel: 3, medicalCenterLevel: 1);

      final updatedTraining = await repository.watchTraining(_clubId).first;
      expect(updatedTraining.isOccupied(0), isFalse);

      final playerDoc =
          await firestore.collection('clubs').doc(_clubId).collection('players').doc(_playerId).get();
      expect((playerDoc.data()!['xp'] as num).toInt(), greaterThan(0));
    });
  });

  group('TrainingRepository.rushWithDiamonds', () {
    test('throws InsufficientTrainingBalanceException without enough diamonds', () async {
      final firestore = FakeFirebaseFirestore();
      await _seedPlayer(firestore);
      await firestore.collection('clubs').doc(_clubId).collection('wallet').doc('current').set({'diamonds': 0});
      await firestore.collection('clubs').doc(_clubId).collection('training').doc('current').set({
        'slots': {
          '0': {
            'playerId': _playerId,
            'startedAt': DateTime.now().millisecondsSinceEpoch,
            'completesAt': DateTime.now().add(const Duration(hours: 2)).millisecondsSinceEpoch,
          },
        },
      });
      final repository = TrainingRepository(firestore: firestore);

      await expectLater(
        repository.rushWithDiamonds(_clubId, 0, trainingGroundLevel: 1, medicalCenterLevel: 1),
        throwsA(isA<InsufficientTrainingBalanceException>()),
      );
    });
  });
}
