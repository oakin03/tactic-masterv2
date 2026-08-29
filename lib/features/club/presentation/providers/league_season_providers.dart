// EN: Riverpod providers exposing LeagueSeasonRepository and the current
//     user's live LeagueSeason stream (Faz 11 — fixtures/standings
//     screens read this instead of the old played-matches-only query).
// TR: LeagueSeasonRepository'i ve mevcut kullanıcının canlı LeagueSeason
//     stream'ini sunan Riverpod provider'ları (Faz 11 — fikstür/puan
//     durumu ekranları artık eski sadece-oynanmış-maçlar sorgusu yerine
//     bunu okur).
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/league_season_repository.dart';
import '../../domain/models/league_season.dart';

final leagueSeasonRepositoryProvider =
    Provider<LeagueSeasonRepository>((ref) => LeagueSeasonRepository());

final currentLeagueSeasonProvider = StreamProvider<LeagueSeason?>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value(null);
  return ref.watch(leagueSeasonRepositoryProvider).watchSeason(uid);
});
