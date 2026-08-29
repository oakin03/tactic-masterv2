// EN: Reads/writes clubs/{clubId}/training/current (Faz 18). Mirrors
//     FacilityRepository's shape closely, with one addition: finishing a
//     session (naturally, via [resolveDueSlots], or rushed) has to also
//     mutate the trained PLAYER's document (apply growth xp via
//     player_growth.dart), not just clear a slot, so every finishing path
//     reads both the training doc and the player doc before writing either.
//     Most methods here are plain read-then-write rather than a Firestore
//     transaction — a single document (or two independent ones with no
//     currency between them), and no concurrent writer to race against in
//     this single-player game (same reasoning SquadRepository/
//     ClubStatsRepository already rely on elsewhere in this project).
//     [rushWithDiamonds] is the one exception: it debits the wallet, so it
//     keeps a real transaction for that read-check-write.
// TR: clubs/{clubId}/training/current'ı okur/yazar (Faz 18).
//     FacilityRepository'nin şeklini yakından yansıtır, tek bir ekyle: bir
//     seansı bitirmek (doğal olarak [resolveDueSlots] ile, ya da
//     hızlandırılarak) sadece bir kutucuğu temizlemek değil, antrenman
//     yapan OYUNCUNUN dokümanını da değiştirmek zorunda (player_growth.dart
//     üzerinden gelişim xp'si uygulamak), bu yüzden bitiren her yol
//     herhangi birini yazmadan önce hem antrenman dokümanını hem oyuncu
//     dokümanını okur. Buradaki çoğu metot bir Firestore transaction'ı
//     yerine düz oku-sonra-yaz — tek bir doküman (ya da aralarında para
//     birimi olmayan iki bağımsız doküman), ve bu tek oyunculu oyunda
//     yarışacak eşzamanlı bir yazıcı yok (bu projede başka yerde
//     SquadRepository/ClubStatsRepository'nin zaten dayandığı aynı
//     gerekçe). [rushWithDiamonds] tek istisna: cüzdanı düştüğü için o
//     oku-kontrol-et-yaz için gerçek bir transaction'ı korur.
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:tactic_master/core/time_rush.dart';
import 'package:tactic_master/features/player/domain/models/player.dart';
import 'package:tactic_master/features/player/domain/player_growth.dart';

import '../domain/models/club_training.dart';
import '../domain/models/training_slot.dart';
import '../domain/training_math.dart';

class TrainingSlotOccupiedException implements Exception {}

class TrainingSlotLockedException implements Exception {}

class PlayerAlreadyTrainingException implements Exception {}

class TrainingSlotEmptyException implements Exception {}

class InsufficientTrainingBalanceException implements Exception {}

class TrainingRepository {
  TrainingRepository({FirebaseFirestore? firestore, Random? random})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _random = random ?? Random();

  final FirebaseFirestore _firestore;
  final Random _random;

  Stream<ClubTraining> watchTraining(String clubId) {
    return _trainingRef(clubId).snapshots().map((doc) => ClubTraining.fromFirestore(doc.data()));
  }

  DocumentReference<Map<String, dynamic>> _trainingRef(String clubId) =>
      _firestore.collection('clubs').doc(clubId).collection('training').doc('current');

  DocumentReference<Map<String, dynamic>> _playerRef(String clubId, String playerId) =>
      _firestore.collection('clubs').doc(clubId).collection('players').doc(playerId);

  Future<void> startTraining(
    String clubId, {
    required int slotIndex,
    required String playerId,
    required int trainingGroundLevel,
  }) async {
    if (slotIndex >= unlockedTrainingSlotCount(trainingGroundLevel)) {
      throw TrainingSlotLockedException();
    }

    final snap = await _trainingRef(clubId).get();
    final training = ClubTraining.fromFirestore(snap.data());

    if (training.isOccupied(slotIndex)) throw TrainingSlotOccupiedException();
    if (training.trainingPlayerIds.contains(playerId)) throw PlayerAlreadyTrainingException();

    final now = DateTime.now();
    final slot = TrainingSlot(
      playerId: playerId,
      startedAt: now,
      completesAt: now.add(trainingSessionDuration(trainingGroundLevel)),
    );
    await _trainingRef(clubId).set(training.withSlot(slotIndex, slot).toFirestoreMap());
  }

  /// EN: Finishes any slot whose session has already elapsed by wall-clock
  /// time — the client-side finalization step, same reasoning as
  /// FacilityRepository.resolveDueUpgrades' header.
  /// TR: Seansı gerçek zamanla zaten geçmiş herhangi bir kutucuğu bitirir —
  /// client-side sonlandırma adımı, FacilityRepository.
  /// resolveDueUpgrades'in başlığıyla aynı gerekçe.
  Future<void> resolveDueSlots(
    String clubId, {
    required int trainingGroundLevel,
    required int medicalCenterLevel,
  }) async {
    final trainingSnap = await _trainingRef(clubId).get();
    final training = ClubTraining.fromFirestore(trainingSnap.data());
    final dueEntries = training.slots.entries.where((e) => e.value.isDue).toList();
    if (dueEntries.isEmpty) return;

    for (final entry in dueEntries) {
      await _finishSlot(clubId, entry.key, entry.value, trainingGroundLevel, medicalCenterLevel);
    }
  }

  Future<void> rushWithDiamonds(
    String clubId,
    int slotIndex, {
    required int trainingGroundLevel,
    required int medicalCenterLevel,
  }) async {
    final walletRef = _firestore.collection('clubs').doc(clubId).collection('wallet').doc('current');

    await _firestore.runTransaction((transaction) async {
      final [trainingSnap, walletSnap] = await Future.wait([
        transaction.get(_trainingRef(clubId)),
        transaction.get(walletRef),
      ]);
      final training = ClubTraining.fromFirestore(trainingSnap.data());
      final slot = training.slotAt(slotIndex);
      if (slot == null) throw TrainingSlotEmptyException();

      final cost = diamondsToRush(slot.remaining);
      final balance = (walletSnap.data()?['diamonds'] as num?)?.toInt() ?? 0;
      if (balance < cost) throw InsufficientTrainingBalanceException();

      final playerSnap = await transaction.get(_playerRef(clubId, slot.playerId));
      final xp = trainingXpReward(trainingGroundLevel: trainingGroundLevel, medicalCenterLevel: medicalCenterLevel);
      transaction.set(walletRef, {'diamonds': balance - cost}, SetOptions(merge: true));
      final grown = _growPlayer(playerSnap, slot.playerId, xp);
      if (grown != null) transaction.set(_playerRef(clubId, slot.playerId), grown);
      transaction.set(_trainingRef(clubId), training.withSlot(slotIndex, null).toFirestoreMap());
    });
  }

  /// EN: Placeholder "watch an ad to finish instantly" action — see
  /// lib/core/time_rush.dart's [kAdsEnabled] header for why this is free
  /// for now.
  /// TR: Yer tutucu "anında bitirmek için reklam izle" aksiyonu — bunun
  /// şimdilik neden ücretsiz olduğu için lib/core/time_rush.dart'ın
  /// [kAdsEnabled] başlığına bakın.
  Future<void> rushWithAd(
    String clubId,
    int slotIndex, {
    required int trainingGroundLevel,
    required int medicalCenterLevel,
  }) async {
    final trainingSnap = await _trainingRef(clubId).get();
    final training = ClubTraining.fromFirestore(trainingSnap.data());
    final slot = training.slotAt(slotIndex);
    if (slot == null) throw TrainingSlotEmptyException();

    final playerSnap = await _playerRef(clubId, slot.playerId).get();
    final xp = trainingXpReward(trainingGroundLevel: trainingGroundLevel, medicalCenterLevel: medicalCenterLevel);
    final grown = _growPlayer(playerSnap, slot.playerId, xp);
    if (grown != null) await _playerRef(clubId, slot.playerId).set(grown);
    await _trainingRef(clubId).set(training.withSlot(slotIndex, null).toFirestoreMap());
  }

  Future<void> _finishSlot(
    String clubId,
    int slotIndex,
    TrainingSlot slot,
    int trainingGroundLevel,
    int medicalCenterLevel,
  ) async {
    final [trainingSnap, playerSnap] = await Future.wait([
      _trainingRef(clubId).get(),
      _playerRef(clubId, slot.playerId).get(),
    ]);
    final training = ClubTraining.fromFirestore(trainingSnap.data());
    final currentSlot = training.slotAt(slotIndex);
    if (currentSlot == null || currentSlot.playerId != slot.playerId) return;

    final xp = trainingXpReward(trainingGroundLevel: trainingGroundLevel, medicalCenterLevel: medicalCenterLevel);
    final grown = _growPlayer(playerSnap, currentSlot.playerId, xp);
    if (grown != null) await _playerRef(clubId, currentSlot.playerId).set(grown);
    await _trainingRef(clubId).set(training.withSlot(slotIndex, null).toFirestoreMap());
  }

  /// EN: Applies growth xp to the trained player and returns the updated
  /// Firestore map to write, or null if the player document no longer
  /// exists (nothing to grow).
  /// TR: Antrenman yapan oyuncuya gelişim xp'si uygular ve yazılacak
  /// güncellenmiş Firestore map'ini döner, ya da oyuncu dokümanı artık yoksa
  /// null (büyütülecek bir şey yok).
  Map<String, dynamic>? _growPlayer(
    DocumentSnapshot<Map<String, dynamic>> playerSnap,
    String playerId,
    int xp,
  ) {
    final playerData = playerSnap.data();
    if (playerData == null) return null;
    final player = Player.fromFirestore(playerId, playerData);
    final grown = applyXp(player, xp, _random);
    return grown.player.toFirestoreMap();
  }
}
