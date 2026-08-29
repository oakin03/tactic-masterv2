// EN: Riverpod providers exposing the current user's squad as a live stream.
// TR: Mevcut kullanıcının kadrosunu canlı bir stream olarak sunan Riverpod
//     provider'ları.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/squad_repository.dart';
import '../../domain/models/player.dart';

final squadRepositoryProvider = Provider<SquadRepository>((ref) => SquadRepository());

final currentSquadProvider = StreamProvider<List<Player>>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value(const []);
  return ref.watch(squadRepositoryProvider).watchSquad(uid);
});
