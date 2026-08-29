// EN: Unit tests for the Faz 16 online mode's client-side pieces:
//     JoinQueueOutcome.fromJson (parsing the Worker's HTTP response) and
//     OnlineMatchRepository's Firestore-backed streams. Uses
//     fake_cloud_firestore instead of a real Firebase backend for the
//     latter; the Worker call itself isn't exercised here (that's
//     workers/src/onlineMatchmaking.ts's job, verified by `tsc --noEmit`
//     and manual review — this project has no JS/TS test runner set up
//     for the Worker yet).
// TR: Faz 16 online modunun client-side parçaları için birim testleri:
//     JoinQueueOutcome.fromJson (Worker'ın HTTP yanıtını ayrıştırma) ve
//     OnlineMatchRepository'nin Firestore destekli stream'leri. İkincisi
//     için gerçek bir Firebase backend yerine fake_cloud_firestore
//     kullanır; Worker çağrısının kendisi burada test edilmiyor (bu,
//     workers/src/onlineMatchmaking.ts'in işi, `tsc --noEmit` ve elle
//     inceleme ile doğrulanır — bu projede Worker için henüz kurulmuş bir
//     JS/TS test çalıştırıcısı yok).
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/online_match/data/online_match_repository.dart';

const _clubId = 'club-1';

void main() {
  group('JoinQueueOutcome.fromJson', () {
    test('matched: true parses opponentName/scores/stats into a MatchResult', () {
      final outcome = JoinQueueOutcome.fromJson({
        'matched': true,
        'matchId': 'm1',
        'opponentName': 'Rakip SK',
        'homeScore': 2,
        'awayScore': 1,
        'stats': {
          'home': {
            'possession': 55,
            'shots': 12,
            'shotsOnTarget': 5,
            'xg': 1.8,
            'fouls': 9,
            'yellowCards': 0,
            'redCards': 0,
            'offside': 2,
            'corners': 5,
          },
          'away': {
            'possession': 45,
            'shots': 8,
            'shotsOnTarget': 3,
            'xg': 1.1,
            'fouls': 11,
            'yellowCards': 0,
            'redCards': 0,
            'offside': 1,
            'corners': 3,
          },
        },
      });

      expect(outcome.matched, isTrue);
      expect(outcome.result, isNotNull);
      expect(outcome.result!.opponentName, 'Rakip SK');
      expect(outcome.result!.homeScore, 2);
      expect(outcome.result!.awayScore, 1);
      expect(outcome.result!.events, isEmpty);
      expect(outcome.result!.stats.home.possession, 55);
      expect(outcome.result!.stats.away.xg, 1.1);
    });

    test('matched: false carries no result', () {
      final outcome = JoinQueueOutcome.fromJson({'matched': false});
      expect(outcome.matched, isFalse);
      expect(outcome.result, isNull);
    });
  });

  group('OnlineMatchRepository.watchIsQueued', () {
    test('is true only while a queue doc exists for the club', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = OnlineMatchRepository(firestore: firestore);

      expect(await repository.watchIsQueued(_clubId).first, isFalse);

      await firestore.collection('onlineMatchmakingQueue').doc(_clubId).set({
        'clubName': 'Test FC',
        'squadAverageRating': 60,
        'leagueTypeCode': 'bronze',
        'queuedAt': Timestamp.now(),
      });
      expect(await repository.watchIsQueued(_clubId).first, isTrue);

      await repository.leaveQueue(_clubId);
      expect(await repository.watchIsQueued(_clubId).first, isFalse);
    });
  });

  group('OnlineMatchRepository.watchLatestOnlineMatch', () {
    test('emits null when no online match has been played yet', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = OnlineMatchRepository(firestore: firestore);

      expect(await repository.watchLatestOnlineMatch(_clubId).first, isNull);
    });

    test('emits the most recently played match by playedAt', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = OnlineMatchRepository(firestore: firestore);
      final history = firestore.collection('clubs').doc(_clubId).collection('onlineMatchHistory');

      await history.doc('older').set({
        'opponentName': 'Eski Rakip',
        'homeScore': 1,
        'awayScore': 1,
        'events': [],
        'stats': _emptyStatsMap(),
        'playedAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
      });
      await history.doc('newer').set({
        'opponentName': 'Yeni Rakip',
        'homeScore': 3,
        'awayScore': 0,
        'events': [],
        'stats': _emptyStatsMap(),
        'playedAt': Timestamp.fromDate(DateTime(2026, 1, 2)),
      });

      final latest = await repository.watchLatestOnlineMatch(_clubId).first;
      expect(latest, isNotNull);
      expect(latest!.$1, 'newer');
      expect(latest.$2.opponentName, 'Yeni Rakip');
    });
  });
}

Map<String, dynamic> _emptyStatsMap() {
  const team = {
    'possession': 50,
    'shots': 10,
    'shotsOnTarget': 4,
    'xg': 1.0,
    'fouls': 8,
    'yellowCards': 0,
    'redCards': 0,
    'offside': 1,
    'corners': 4,
  };
  return {'home': team, 'away': team};
}
