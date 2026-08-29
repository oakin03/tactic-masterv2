// EN: Unit tests for TournamentRepository's Firestore-backed reads and its
//     one Firestore write (claimRewardPack) — uses fake_cloud_firestore
//     instead of a real Firebase backend, same approach as
//     online_match_repository_test.dart. The Worker HTTP calls
//     (registerForTournament/pokeAdvanceIfDue) aren't exercised here — see
//     that file's header for why this project has no JS/TS test runner to
//     verify the Worker side with; workers/src/tournament.ts is verified by
//     `tsc --noEmit` and manual review instead.
// TR: TournamentRepository'nin Firestore destekli okumaları ve tek
//     Firestore yazması (claimRewardPack) için birim testleri — gerçek bir
//     Firebase backend yerine fake_cloud_firestore kullanır,
//     online_match_repository_test.dart ile aynı yaklaşım. Worker HTTP
//     çağrıları (registerForTournament/pokeAdvanceIfDue) burada test
//     edilmiyor — bu projenin Worker tarafını doğrulayacak bir JS/TS test
//     çalıştırıcısı olmadığı için o dosyanın başlığına bakın;
//     workers/src/tournament.ts bunun yerine `tsc --noEmit` ve elle
//     inceleme ile doğrulanır.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/tournament/data/tournament_repository.dart';
import 'package:tactic_master/features/tournament/domain/models/tournament_season.dart';
import 'package:tactic_master/features/tournament/domain/tournament_rewards.dart';

const _seasonId = 't-2026-08-30';
const _clubId = 'club-1';
const _opponentId = 'club-2';

Future<void> _seedSeason(FakeFirebaseFirestore firestore, {String status = 'active'}) {
  return firestore.collection('tournamentSeasons').doc(_seasonId).set({
    'status': status,
    'registrationOpensAt': Timestamp.fromDate(DateTime.utc(2026, 8, 29, 21)),
    'registrationClosesAt': Timestamp.fromDate(DateTime.utc(2026, 8, 31, 3)),
    'bracketSize': 4,
    'currentRound': 2,
    'roundScheduleAt': [
      Timestamp.fromDate(DateTime.utc(2026, 8, 31, 5)),
      Timestamp.fromDate(DateTime.utc(2026, 8, 31, 17)),
    ],
  });
}

void main() {
  group('TournamentRepository.fetchLatestSeason', () {
    test('returns null when no season document exists yet', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = TournamentRepository(firestore: firestore);
      expect(await repository.fetchLatestSeason(), isNull);
    });

    test('returns the most recently opened season', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('tournamentSeasons').doc('t-2026-08-23').set({
        'status': 'finished',
        'registrationOpensAt': Timestamp.fromDate(DateTime.utc(2026, 8, 22, 21)),
        'registrationClosesAt': Timestamp.fromDate(DateTime.utc(2026, 8, 24, 3)),
        'bracketSize': 2,
        'currentRound': 1,
        'roundScheduleAt': [Timestamp.fromDate(DateTime.utc(2026, 8, 24, 5))],
      });
      await _seedSeason(firestore);

      final repository = TournamentRepository(firestore: firestore);
      final season = await repository.fetchLatestSeason();

      expect(season, isNotNull);
      expect(season!.id, _seasonId);
      expect(season.status, TournamentSeasonStatus.active);
      expect(season.bracketSize, 4);
      expect(season.currentRound, 2);
      expect(season.totalRounds, 2);
      // EN/TR: fake_cloud_firestore's Timestamp.toDate() (like the real SDK)
      // returns a LOCAL-flagged DateTime for the same instant, not a UTC one
      // — comparing with isAtSameMomentAs rather than `==`/expect(a, b),
      // since Dart's DateTime.== also checks the isUtc flag and would
      // otherwise report two equal instants as unequal on a non-UTC test
      // machine.
      expect(season.currentRoundKickoffAt!.isAtSameMomentAs(DateTime.utc(2026, 8, 31, 17)), isTrue);
    });
  });

  group('TournamentRepository.fetchMyRegistration', () {
    test('returns null when the club never registered', () async {
      final firestore = FakeFirebaseFirestore();
      await _seedSeason(firestore);
      final repository = TournamentRepository(firestore: firestore);
      expect(await repository.fetchMyRegistration(_seasonId, _clubId), isNull);
    });

    test('returns the registration once it exists', () async {
      final firestore = FakeFirebaseFirestore();
      await _seedSeason(firestore);
      await firestore
          .collection('tournamentSeasons')
          .doc(_seasonId)
          .collection('registrations')
          .doc(_clubId)
          .set({'clubName': 'Test FC', 'squadAverageRating': 78, 'registeredAt': Timestamp.now()});

      final repository = TournamentRepository(firestore: firestore);
      final registration = await repository.fetchMyRegistration(_seasonId, _clubId);

      expect(registration, isNotNull);
      expect(registration!.clubName, 'Test FC');
      expect(registration.squadAverageRating, 78);
    });
  });

  group('TournamentRepository.fetchMyLatestMatch', () {
    test('returns null when the club has no matches this season', () async {
      final firestore = FakeFirebaseFirestore();
      await _seedSeason(firestore);
      final repository = TournamentRepository(firestore: firestore);
      expect(await repository.fetchMyLatestMatch(_seasonId, _clubId), isNull);
    });

    test('finds the highest-round match regardless of which side the club is on', () async {
      final firestore = FakeFirebaseFirestore();
      await _seedSeason(firestore);
      final matches = firestore.collection('tournamentSeasons').doc(_seasonId).collection('matches');

      await matches.doc('r1_s0').set({
        'round': 1,
        'slot': 0,
        'clubAId': _clubId,
        'clubAName': 'Test FC',
        'clubAIsBot': false,
        'clubBId': 'bot-x',
        'clubBName': 'Bot FC',
        'clubBIsBot': true,
        'winnerId': _clubId,
        'winnerName': 'Test FC',
        'homeScore': 3,
        'awayScore': 1,
        'playedAt': Timestamp.now(),
      });
      await matches.doc('r2_s0').set({
        'round': 2,
        'slot': 0,
        'clubAId': _opponentId,
        'clubAName': 'Rakip SK',
        'clubAIsBot': false,
        'clubBId': _clubId,
        'clubBName': 'Test FC',
        'clubBIsBot': false,
      });

      final repository = TournamentRepository(firestore: firestore);
      final latest = await repository.fetchMyLatestMatch(_seasonId, _clubId);

      expect(latest, isNotNull);
      expect(latest!.round, 2);
      expect(latest.isPlayed, isFalse);
      expect(latest.opponentNameFor(_clubId), 'Rakip SK');
    });
  });

  group('TournamentRepository.claimRewardPack', () {
    test('rolls the reward player pack and marks it claimed, exactly once', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = TournamentRepository(firestore: firestore);
      final reward = tournamentRewardFor(isWinner: true);

      expect(await repository.hasClaimedRewardPack(_clubId, _seasonId), isFalse);

      await repository.claimRewardPack(clubId: _clubId, seasonId: _seasonId, reward: reward);

      final players = await firestore.collection('clubs').doc(_clubId).collection('players').get();
      expect(players.docs.length, reward.packPlayerCount);
      expect(await repository.hasClaimedRewardPack(_clubId, _seasonId), isTrue);

      // EN/TR: A second claim call must be a no-op — no extra players rolled.
      await repository.claimRewardPack(clubId: _clubId, seasonId: _seasonId, reward: reward);
      final playersAfterSecondClaim =
          await firestore.collection('clubs').doc(_clubId).collection('players').get();
      expect(playersAfterSecondClaim.docs.length, reward.packPlayerCount);
    });
  });
}
