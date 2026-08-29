// EN: Riverpod providers exposing the current user's club as a live stream.
// TR: Mevcut kullanıcının kulübünü canlı bir stream olarak sunan Riverpod
//     provider'ları.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/club_repository.dart';
import '../../domain/models/club.dart';

final clubRepositoryProvider = Provider<ClubRepository>((ref) => ClubRepository());

final currentClubProvider = StreamProvider<Club?>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value(null);
  return ref.watch(clubRepositoryProvider).watchClub(uid);
});
