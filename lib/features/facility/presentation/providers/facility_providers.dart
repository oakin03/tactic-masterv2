// EN: Riverpod providers exposing the current user's club facilities
//     (Faz 13) as a live stream.
// TR: Mevcut kullanıcının kulüp tesislerini (Faz 13) canlı bir stream
//     olarak sunan Riverpod provider'ları.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/facility_repository.dart';
import '../../domain/models/club_facilities.dart';

final facilityRepositoryProvider = Provider<FacilityRepository>((ref) => FacilityRepository());

final currentFacilitiesProvider = StreamProvider<ClubFacilities>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value(const ClubFacilities.initial());
  return ref.watch(facilityRepositoryProvider).watchFacilities(uid);
});
