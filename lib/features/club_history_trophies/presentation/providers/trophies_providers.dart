// EN: Riverpod providers exposing TrophiesRepository and the current
//     user's live trophy cabinet.
// TR: TrophiesRepository'i ve mevcut kullanıcının canlı kupa dolabını sunan
//     Riverpod provider'ları.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/trophies_repository.dart';
import '../../domain/models/trophy.dart';

final trophiesRepositoryProvider =
    Provider<TrophiesRepository>((ref) => TrophiesRepository());

final currentTrophiesProvider = StreamProvider<List<Trophy>>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value(const []);
  return ref.watch(trophiesRepositoryProvider).watchTrophies(uid);
});
