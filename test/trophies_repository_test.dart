// EN: Unit tests for TrophiesRepository — missing trophies default to zero,
//     and incrementing raises only the offline count (project doc section
//     8.2).
// TR: TrophiesRepository için birim testleri — eksik kupalar varsayılan
//     olarak sıfırdır, artırma sadece offline sayısını yükseltir (proje
//     dokümanı bölüm 8.2).
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/club_history_trophies/data/trophies_repository.dart';
import 'package:tactic_master/features/club_history_trophies/domain/models/trophy.dart';

void main() {
  group('TrophiesRepository', () {
    test('watchTrophies fills in all 5 trophy types, defaulting to zero',
        () async {
      final firestore = FakeFirebaseFirestore();
      final repository = TrophiesRepository(firestore: firestore);

      final trophies = await repository.watchTrophies('club-1').first;

      expect(trophies.length, TrophyId.values.length);
      expect(trophies.every((t) => !t.isEarned), isTrue);
    });

    test('incrementOfflineTrophy raises only offlineCount', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = TrophiesRepository(firestore: firestore);

      await repository.incrementOfflineTrophy('club-1', TrophyId.bronze);
      await repository.incrementOfflineTrophy('club-1', TrophyId.bronze);

      final trophies = await repository.watchTrophies('club-1').first;
      final bronze = trophies.firstWhere((t) => t.id == TrophyId.bronze);

      expect(bronze.offlineCount, 2);
      expect(bronze.onlineCount, 0);
      expect(bronze.isEarned, isTrue);
    });

    test('a trophy with zero of both counts is not earned', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = TrophiesRepository(firestore: firestore);
      await repository.incrementOfflineTrophy('club-1', TrophyId.bronze);

      final trophies = await repository.watchTrophies('club-1').first;
      final silver = trophies.firstWhere((t) => t.id == TrophyId.silver);

      expect(silver.isEarned, isFalse);
    });
  });
}
