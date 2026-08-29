// EN: Riverpod providers exposing the current user's achievement progress as
//     a live stream — same shape as facility_providers.dart.
// TR: Mevcut kullanıcının başarı ilerlemesini canlı bir stream olarak sunan
//     Riverpod provider'ları — facility_providers.dart ile aynı şekil.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/achievements_repository.dart';
import '../../domain/models/achievement_progress.dart';

final achievementsRepositoryProvider =
    Provider<AchievementsRepository>((ref) => AchievementsRepository());

final currentAchievementProgressProvider = StreamProvider<AchievementProgress>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value(const AchievementProgress.initial());
  return ref.watch(achievementsRepositoryProvider).watchProgress(uid);
});
