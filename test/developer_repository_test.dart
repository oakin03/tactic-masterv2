// EN: Unit tests for DeveloperRepository (Faz 15). Uses fake_cloud_firestore
//     instead of a real Firebase backend.
// TR: DeveloperRepository için birim testleri (Faz 15). Gerçek bir Firebase
//     backend yerine fake_cloud_firestore kullanır.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/club/domain/models/league_type.dart';
import 'package:tactic_master/features/developer/data/developer_repository.dart';

const _clubId = 'club-1';

void main() {
  group('DeveloperRepository.grantSoftCurrency', () {
    test('increments softCurrency without touching diamonds', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('clubs').doc(_clubId).collection('wallet').doc('current').set({
        'diamonds': 42,
        'softCurrency': 10,
      });
      final repository = DeveloperRepository(firestore: firestore);

      await repository.grantSoftCurrency(_clubId, 1000);

      final wallet = await firestore
          .collection('clubs')
          .doc(_clubId)
          .collection('wallet')
          .doc('current')
          .get();
      expect(wallet.data()!['softCurrency'], 1010);
      expect(wallet.data()!['diamonds'], 42);
    });
  });

  group('DeveloperRepository.setLeague', () {
    test('overwrites currentLeague on the club document', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('clubs').doc(_clubId).set({
        'name': 'Test FC',
        'currentLeague': {'type': 'bronze', 'level': 5},
      });
      final repository = DeveloperRepository(firestore: firestore);

      await repository.setLeague(_clubId, type: LeagueType.gold, level: 2);

      final club = await firestore.collection('clubs').doc(_clubId).get();
      expect(club.data()!['currentLeague'], {'type': 'gold', 'level': 2});
      // EN/TR: Other fields (name) survive an `update` write untouched.
      expect(club.data()!['name'], 'Test FC');
    });
  });
}
