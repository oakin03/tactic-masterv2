// EN: Riverpod providers exposing the current user's club identity
//     (crest + kits) as a live stream.
// TR: Mevcut kullanıcının kulüp kimliğini (amblem + formalar) canlı bir
//     stream olarak sunan Riverpod provider'ları.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/club_identity_repository.dart';
import '../../domain/models/club_identity.dart';

final clubIdentityRepositoryProvider =
    Provider<ClubIdentityRepository>((ref) => ClubIdentityRepository());

final currentClubIdentityProvider = StreamProvider<ClubIdentity>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value(ClubIdentity.initial());
  return ref.watch(clubIdentityRepositoryProvider).watchIdentity(uid);
});
