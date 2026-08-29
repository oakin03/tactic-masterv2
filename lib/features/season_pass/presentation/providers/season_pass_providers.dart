// EN: Riverpod providers exposing the current user's season pass (Faz 14)
//     as a live stream.
// TR: Mevcut kullanıcının pass sistemini (Faz 14) canlı bir stream olarak
//     sunan Riverpod provider'ları.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/season_pass_repository.dart';
import '../../domain/models/season_pass.dart';

final seasonPassRepositoryProvider = Provider<SeasonPassRepository>((ref) => SeasonPassRepository());

final currentSeasonPassProvider = StreamProvider<SeasonPass>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value(const SeasonPass.initial());
  return ref.watch(seasonPassRepositoryProvider).watchSeasonPass(uid);
});
