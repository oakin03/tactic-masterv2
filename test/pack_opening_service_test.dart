// EN: Unit tests for PackOpeningService (project doc section 9 — gacha).
//     Uses fake_cloud_firestore and a seeded Random for determinism.
// TR: PackOpeningService için birim testleri (proje dokümanı bölüm 9 —
//     gacha). Belirlenebilirlik için fake_cloud_firestore ve tohumlanmış
//     bir Random kullanır.
import 'dart:math';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/club/domain/models/league_type.dart';
import 'package:tactic_master/features/shop/data/pack_opening_service.dart';

void main() {
  group('PackOpeningService.openPack', () {
    test('deducts softCurrency and writes players for pack_1', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore
          .collection('clubs')
          .doc('club-1')
          .collection('wallet')
          .doc('current')
          .set({'diamonds': 0, 'softCurrency': 200});
      final service = PackOpeningService(firestore: firestore, random: Random(1));

      final players = await service.openPack(
        clubId: 'club-1',
        packId: 'pack_1',
        leagueType: LeagueType.bronze,
      );

      expect(players, hasLength(1));

      final wallet = await firestore
          .collection('clubs')
          .doc('club-1')
          .collection('wallet')
          .doc('current')
          .get();
      expect(wallet.data()!['softCurrency'], 50); // 200 - 150

      final squad = await firestore
          .collection('clubs')
          .doc('club-1')
          .collection('players')
          .get();
      expect(squad.docs, hasLength(1));

      final purchases = await firestore
          .collection('clubs')
          .doc('club-1')
          .collection('purchases')
          .get();
      expect(purchases.docs, hasLength(1));
      expect(purchases.docs.single.data()['type'], 'pack');
    });

    test('throws InsufficientBalanceException without enough currency and writes nothing',
        () async {
      final firestore = FakeFirebaseFirestore();
      await firestore
          .collection('clubs')
          .doc('club-1')
          .collection('wallet')
          .doc('current')
          .set({'diamonds': 0, 'softCurrency': 10});
      final service = PackOpeningService(firestore: firestore, random: Random(2));

      await expectLater(
        service.openPack(clubId: 'club-1', packId: 'pack_1', leagueType: LeagueType.bronze),
        throwsA(isA<InsufficientBalanceException>()),
      );

      final squad = await firestore
          .collection('clubs')
          .doc('club-1')
          .collection('players')
          .get();
      expect(squad.docs, isEmpty);
    });

    test('rolls players with overall ratings within the platinum tier ceiling',
        () async {
      final firestore = FakeFirebaseFirestore();
      await firestore
          .collection('clubs')
          .doc('club-1')
          .collection('wallet')
          .doc('current')
          .set({'diamonds': 500, 'softCurrency': 0});
      final service = PackOpeningService(firestore: firestore, random: Random(3));

      final players = await service.openPack(
        clubId: 'club-1',
        packId: 'pack_3',
        leagueType: LeagueType.platinum,
      );

      expect(players, hasLength(3));
      for (final player in players) {
        expect(player.overallRating, inInclusiveRange(74, 97));
        expect(player.acquiredFromPackId, 'pack_3');
      }
    });
  });
}
