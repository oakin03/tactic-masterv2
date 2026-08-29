// EN: Unit tests for SquadRepository's one-time starter squad generation
//     (project doc section 14's onboarding flow needs a non-empty squad).
//     Uses fake_cloud_firestore instead of a real Firebase backend.
// TR: SquadRepository'nin bir kerelik başlangıç kadrosu üretimi için birim
//     testleri (proje dokümanı bölüm 14'teki onboarding akışının boş
//     olmayan bir kadroya ihtiyacı var). Gerçek bir Firebase backend yerine
//     fake_cloud_firestore kullanır.
import 'dart:math';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/player/data/squad_repository.dart';
import 'package:tactic_master/features/player/domain/models/player_position.dart';

void main() {
  group('SquadRepository.seedStarterSquad', () {
    test('writes exactly 18 players covering every position', () async {
      final firestore = FakeFirebaseFirestore();
      final repository =
          SquadRepository(firestore: firestore, random: Random(42));

      await repository.seedStarterSquad('club-1');

      final snapshot = await firestore
          .collection('clubs')
          .doc('club-1')
          .collection('players')
          .get();

      expect(snapshot.docs.length, 18);

      final positions = snapshot.docs
          .map((doc) => PlayerPosition.fromCode(doc.data()['position'] as String))
          .toSet();
      expect(positions, PlayerPosition.values.toSet());
    });

    test('generated players have ratings within the placeholder range',
        () async {
      final firestore = FakeFirebaseFirestore();
      final repository =
          SquadRepository(firestore: firestore, random: Random(7));

      await repository.seedStarterSquad('club-2');

      final squad = await repository.watchSquad('club-2').first;

      for (final player in squad) {
        expect(player.overallRating, inInclusiveRange(55, 68));
        expect(player.age, inInclusiveRange(18, 33));
        expect(player.stamina, inInclusiveRange(60, 85));
        expect(player.potential, greaterThanOrEqualTo(player.overallRating));
        expect(player.potential, lessThanOrEqualTo(99));
        expect(player.level, 1);
        expect(player.name, isNotEmpty);
      }
    });
  });

  group('SquadRepository.recordCareerStatsForMatch (Faz 12)', () {
    test('increments appearances for every starter and tallies goals/cards for scorers', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = SquadRepository(firestore: firestore, random: Random(3));
      await repository.seedStarterSquad('club-3');
      final squad = await repository.watchSquad('club-3').first;
      final scorer = squad.first;
      final cardedPlayer = squad[1];
      final untouchedPlayer = squad[2];

      await repository.recordCareerStatsForMatch(
        'club-3',
        appearedPlayerIds: [scorer.id, cardedPlayer.id, untouchedPlayer.id],
        goalsByPlayerId: {scorer.id: 2},
        yellowCardsByPlayerId: {cardedPlayer.id: 1},
        redCardsByPlayerId: const {},
      );

      final updatedSquad = await repository.watchSquad('club-3').first;
      final updatedById = {for (final p in updatedSquad) p.id: p};

      expect(updatedById[scorer.id]!.careerAppearances, 1);
      expect(updatedById[scorer.id]!.careerGoals, 2);
      expect(updatedById[cardedPlayer.id]!.careerAppearances, 1);
      expect(updatedById[cardedPlayer.id]!.careerYellowCards, 1);
      expect(updatedById[untouchedPlayer.id]!.careerAppearances, 1);
      expect(updatedById[untouchedPlayer.id]!.careerGoals, 0);

      // EN/TR: A non-appearing squad member's counters are untouched.
      final benchedPlayer = squad[3];
      expect(updatedById[benchedPlayer.id]!.careerAppearances, 0);
    });

    test('is a no-op when no players appeared', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = SquadRepository(firestore: firestore, random: Random(4));
      await repository.seedStarterSquad('club-4');

      await repository.recordCareerStatsForMatch(
        'club-4',
        appearedPlayerIds: const [],
        goalsByPlayerId: const {},
        yellowCardsByPlayerId: const {},
        redCardsByPlayerId: const {},
      );

      final squad = await repository.watchSquad('club-4').first;
      expect(squad.every((p) => p.careerAppearances == 0), isTrue);
    });
  });
}
