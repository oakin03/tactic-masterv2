// EN: Riverpod providers exposing TacticsRepository and the current user's
//     live Lineup stream.
// TR: TacticsRepository'i ve mevcut kullanıcının canlı Lineup stream'ini
//     sunan Riverpod provider'ları.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/tactics_repository.dart';
import '../../domain/models/lineup.dart';

final tacticsRepositoryProvider =
    Provider<TacticsRepository>((ref) => TacticsRepository());

final currentLineupProvider = StreamProvider<Lineup?>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value(null);
  return ref.watch(tacticsRepositoryProvider).watchLineup(uid);
});
