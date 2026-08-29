// EN: Unit tests for the ClubStats domain model (project doc section 7.1)
//     and ClubStatsRepository's increment logic.
// TR: ClubStats domain modeli (proje dokümanı bölüm 7.1) ve
//     ClubStatsRepository'nin artırma mantığı için birim testleri.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/club/data/club_stats_repository.dart';
import 'package:tactic_master/features/club/domain/models/club_stats.dart';

void main() {
  group('ClubStats', () {
    test('zero() has 0% win percentage (no division by zero)', () {
      const stats = ClubStats.zero();
      expect(stats.winPercentage, 0);
    });

    test('winPercentage is computed from wins/totalMatches', () {
      const stats = ClubStats(
        totalMatches: 4,
        wins: 3,
        draws: 0,
        losses: 1,
        goalsFor: 10,
        goalsAgainst: 4,
      );
      expect(stats.winPercentage, 75);
    });

    test('fromFirestore defaults missing fields to zero', () {
      final stats = ClubStats.fromFirestore({'totalMatches': 5});
      expect(stats.totalMatches, 5);
      expect(stats.wins, 0);
    });

    test('fromFirestore(null) is all zeros', () {
      final stats = ClubStats.fromFirestore(null);
      expect(stats.totalMatches, 0);
      expect(stats.winPercentage, 0);
    });
  });

  group('ClubStatsRepository.recordOfflineMatchResult', () {
    test('accumulates totals across multiple matches', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = ClubStatsRepository(firestore: firestore);

      await repository.recordOfflineMatchResult(
        'club-1',
        won: true,
        drew: false,
        goalsFor: 3,
        goalsAgainst: 1,
      );
      await repository.recordOfflineMatchResult(
        'club-1',
        won: false,
        drew: true,
        goalsFor: 1,
        goalsAgainst: 1,
      );
      await repository.recordOfflineMatchResult(
        'club-1',
        won: false,
        drew: false,
        goalsFor: 0,
        goalsAgainst: 2,
      );

      final stats = await repository.watchOfflineStats('club-1').first;

      expect(stats.totalMatches, 3);
      expect(stats.wins, 1);
      expect(stats.draws, 1);
      expect(stats.losses, 1);
      expect(stats.goalsFor, 4);
      expect(stats.goalsAgainst, 4);
    });
  });
}
