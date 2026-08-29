// EN: Riverpod providers exposing the current user's club training state
//     (Faz 18) as a live stream.
// TR: Mevcut kullanıcının kulüp antrenman durumunu (Faz 18) canlı bir
//     stream olarak sunan Riverpod provider'ları.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/training_repository.dart';
import '../../domain/models/club_training.dart';

final trainingRepositoryProvider = Provider<TrainingRepository>((ref) => TrainingRepository());

final currentTrainingProvider = StreamProvider<ClubTraining>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value(const ClubTraining.initial());
  return ref.watch(trainingRepositoryProvider).watchTraining(uid);
});
