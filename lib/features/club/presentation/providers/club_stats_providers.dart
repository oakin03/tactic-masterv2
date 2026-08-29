// EN: Riverpod providers exposing ClubStatsRepository and the current
//     user's live offline/online ClubStats streams.
// TR: ClubStatsRepository'i ve mevcut kullanıcının canlı offline/online
//     ClubStats stream'lerini sunan Riverpod provider'ları.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/club_stats_repository.dart';
import '../../domain/models/club_stats.dart';

final clubStatsRepositoryProvider =
    Provider<ClubStatsRepository>((ref) => ClubStatsRepository());

final currentOfflineStatsProvider = StreamProvider<ClubStats>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value(const ClubStats.zero());
  return ref.watch(clubStatsRepositoryProvider).watchOfflineStats(uid);
});

final currentOnlineStatsProvider = StreamProvider<ClubStats>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value(const ClubStats.zero());
  return ref.watch(clubStatsRepositoryProvider).watchOnlineStats(uid);
});
