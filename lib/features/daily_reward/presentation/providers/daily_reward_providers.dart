// EN: Riverpod providers exposing the current user's daily reward streak
//     state (Faz 18) as a live stream.
// TR: Mevcut kullanıcının günlük ödül serisi durumunu (Faz 18) canlı bir
//     stream olarak sunan Riverpod provider'ları.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/daily_reward_repository.dart';
import '../../domain/models/daily_reward_state.dart';

final dailyRewardRepositoryProvider = Provider<DailyRewardRepository>((ref) => DailyRewardRepository());

final currentDailyRewardProvider = StreamProvider<DailyRewardState>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value(const DailyRewardState.initial());
  return ref.watch(dailyRewardRepositoryProvider).watchState(uid);
});
