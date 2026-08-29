// EN: Unit tests for AchievementsRepository (Faz 19): the additive
//     recordMatchResult counters and the transactional claim flow. Uses
//     fake_cloud_firestore instead of a real Firebase backend — same style
//     as facility_repository_test.dart/season_pass_repository_test.dart.
// TR: AchievementsRepository için birim testleri (Faz 19): toplamsal
//     recordMatchResult sayaçları ve transactional talep akışı. Gerçek bir
//     Firebase backend yerine fake_cloud_firestore kullanır —
//     facility_repository_test.dart/season_pass_repository_test.dart ile
//     aynı stil.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/achievements/data/achievements_repository.dart';
import 'package:tactic_master/features/achievements/domain/achievement_catalog.dart';

const _clubId = 'club-1';

void main() {
  group('AchievementsRepository.recordMatchResult', () {
    test('increments all five counters on a winning, clean-sheet, disciplined match', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = AchievementsRepository(firestore: firestore);

      await repository.recordMatchResult(
        _clubId,
        goalsScored: 3,
        won: true,
        cleanSheet: true,
        disciplined: true,
      );

      final progress = await repository.watchProgress(_clubId).first;
      expect(progress.totalGoals, 3);
      expect(progress.totalWins, 1);
      expect(progress.totalAppearances, 1);
      expect(progress.totalCleanSheets, 1);
      expect(progress.totalDisciplinedMatches, 1);
    });

    test('accumulates across multiple matches and skips counters for a loss/conceded/carded match', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = AchievementsRepository(firestore: firestore);

      await repository.recordMatchResult(
        _clubId,
        goalsScored: 2,
        won: true,
        cleanSheet: true,
        disciplined: true,
      );
      await repository.recordMatchResult(
        _clubId,
        goalsScored: 1,
        won: false,
        cleanSheet: false,
        disciplined: false,
      );

      final progress = await repository.watchProgress(_clubId).first;
      expect(progress.totalGoals, 3);
      expect(progress.totalWins, 1);
      expect(progress.totalAppearances, 2);
      expect(progress.totalCleanSheets, 1);
      expect(progress.totalDisciplinedMatches, 1);
    });
  });

  group('AchievementsRepository.claim', () {
    test('credits diamonds and marks the achievement claimed once the target is reached', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = AchievementsRepository(firestore: firestore);
      for (var i = 0; i < 10; i++) {
        await repository.recordMatchResult(
          _clubId,
          goalsScored: 1,
          won: false,
          cleanSheet: false,
          disciplined: false,
        );
      }

      await repository.claim(_clubId, 'goals_10');

      final wallet = await firestore
          .collection('clubs')
          .doc(_clubId)
          .collection('wallet')
          .doc('current')
          .get();
      expect(wallet.data()!['diamonds'], achievementById('goals_10').diamondReward);

      final progress = await repository.watchProgress(_clubId).first;
      expect(progress.claimedAchievementIds, contains('goals_10'));
    });

    test('throws AchievementNotReachedException when the counter has not reached the target', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = AchievementsRepository(firestore: firestore);

      await expectLater(
        repository.claim(_clubId, 'goals_10'),
        throwsA(isA<AchievementNotReachedException>()),
      );

      final wallet = await firestore
          .collection('clubs')
          .doc(_clubId)
          .collection('wallet')
          .doc('current')
          .get();
      expect(wallet.data(), isNull);
    });

    test('throws AchievementAlreadyClaimedException on a repeat claim', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = AchievementsRepository(firestore: firestore);
      for (var i = 0; i < 5; i++) {
        await repository.recordMatchResult(
          _clubId,
          goalsScored: 0,
          won: true,
          cleanSheet: false,
          disciplined: false,
        );
      }
      await repository.claim(_clubId, 'wins_5');

      await expectLater(
        repository.claim(_clubId, 'wins_5'),
        throwsA(isA<AchievementAlreadyClaimedException>()),
      );
    });

    test('does not double-credit diamonds when a repeat claim throws', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = AchievementsRepository(firestore: firestore);
      for (var i = 0; i < 5; i++) {
        await repository.recordMatchResult(
          _clubId,
          goalsScored: 0,
          won: true,
          cleanSheet: false,
          disciplined: false,
        );
      }
      await repository.claim(_clubId, 'wins_5');

      await expectLater(
        repository.claim(_clubId, 'wins_5'),
        throwsA(isA<AchievementAlreadyClaimedException>()),
      );

      final wallet = await firestore
          .collection('clubs')
          .doc(_clubId)
          .collection('wallet')
          .doc('current')
          .get();
      expect(wallet.data()!['diamonds'], achievementById('wins_5').diamondReward);
    });
  });
}
