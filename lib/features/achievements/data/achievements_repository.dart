// EN: Reads/writes clubs/{clubId}/achievements/current. [recordMatchResult]
//     is a plain owner merge-write with FieldValue.increment (same simple
//     additive-counter style as ClubStatsRepository.recordOfflineMatchResult
//     — these counters carry no economy risk on their own, they just track
//     progress). Claiming an achievement follows the same transactional
//     pattern as FacilityRepository/SeasonPassRepository: read the progress
//     doc inside a transaction, verify the achievement's target is actually
//     reached by its category's counter and it isn't already claimed, then
//     atomically mark it claimed and credit the wallet — same reasoning as
//     everywhere else in this project's client-side economy (no Blaze/Cloud
//     Functions, no online opponent for this write to be unfair to, see
//     FacilityRepository's header for the shared rationale).
// TR: clubs/{clubId}/achievements/current'ı okur/yazar. [recordMatchResult]
//     FieldValue.increment ile düz bir sahip merge-yazmasıdır
//     (ClubStatsRepository.recordOfflineMatchResult ile aynı basit toplamsal
//     sayaç şekli — bu sayaçlar kendi başlarına bir ekonomi riski taşımaz,
//     sadece ilerlemeyi takip ederler). Bir başarıyı talep etmek,
//     FacilityRepository/SeasonPassRepository ile aynı transactional deseni
//     izler: progress dokümanını bir transaction içinde oku, başarının
//     hedefinin kategorisinin sayacı tarafından gerçekten ulaşıldığını ve
//     henüz talep edilmediğini doğrula, sonra atomik olarak talep edildi
//     işaretle ve cüzdanı kredilendir — bu projenin client-side ekonomisinin
//     her yerindeki aynı gerekçe (Blaze/Cloud Functions yok, bu yazmaya
//     haksızlık edilecek bir online rakip yok, bkz. FacilityRepository'nin
//     başlığındaki paylaşılan gerekçe).
import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/achievement_catalog.dart';
import '../domain/models/achievement_progress.dart';

class AchievementNotReachedException implements Exception {}

class AchievementAlreadyClaimedException implements Exception {}

class AchievementsRepository {
  AchievementsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<AchievementProgress> watchProgress(String clubId) {
    return _firestore
        .collection('clubs')
        .doc(clubId)
        .collection('achievements')
        .doc('current')
        .snapshots()
        .map((doc) => AchievementProgress.fromFirestore(doc.data()));
  }

  /// EN: Called once per finished match (see live_match_screen.dart's
  /// _saveResult, alongside the other independent post-match writes) with
  /// the raw numbers/booleans already computed there — this repository
  /// deliberately never parses a MatchResult itself, keeping it decoupled
  /// from the match engine's models.
  /// TR: Bitmiş her maç için bir kez çağrılır (bkz. live_match_screen.dart'ın
  /// _saveResult'ı, maç sonrası diğer bağımsız yazmaların yanında) — orada
  /// zaten hesaplanmış ham sayılar/booleanlarla. Bu repository bilerek asla
  /// bir MatchResult'ı kendisi ayrıştırmaz, maç motorunun modellerinden
  /// ayrık kalır.
  Future<void> recordMatchResult(
    String clubId, {
    required int goalsScored,
    required bool won,
    required bool cleanSheet,
    required bool disciplined,
  }) {
    final docRef =
        _firestore.collection('clubs').doc(clubId).collection('achievements').doc('current');

    return docRef.set({
      'totalGoals': FieldValue.increment(goalsScored),
      'totalWins': FieldValue.increment(won ? 1 : 0),
      'totalAppearances': FieldValue.increment(1),
      'totalCleanSheets': FieldValue.increment(cleanSheet ? 1 : 0),
      'totalDisciplinedMatches': FieldValue.increment(disciplined ? 1 : 0),
    }, SetOptions(merge: true));
  }

  Future<void> claim(String clubId, String achievementId) async {
    final achievement = achievementById(achievementId);
    final clubRef = _firestore.collection('clubs').doc(clubId);
    final progressRef = clubRef.collection('achievements').doc('current');
    final walletRef = clubRef.collection('wallet').doc('current');

    await _firestore.runTransaction((transaction) async {
      // EN/TR: Both reads are independent, so they're issued concurrently
      // via Future.wait — see SeasonPassRepository._claimTierReward's
      // comment for why this still satisfies the "every get() before any
      // set()" transaction requirement.
      final [progressSnap, walletSnap] = await Future.wait([
        transaction.get(progressRef),
        transaction.get(walletRef),
      ]);

      final progress = AchievementProgress.fromFirestore(progressSnap.data());
      if (progress.isClaimed(achievementId)) throw AchievementAlreadyClaimedException();
      if (progress.valueFor(achievement.category) < achievement.target) {
        throw AchievementNotReachedException();
      }

      final balance = (walletSnap.data()?['diamonds'] as num?)?.toInt() ?? 0;
      final updatedProgress = progress.copyWith(
        claimedAchievementIds: {...progress.claimedAchievementIds, achievementId},
      );

      transaction.set(progressRef, updatedProgress.toFirestoreMap());
      transaction.set(
        walletRef,
        {'diamonds': balance + achievement.diamondReward},
        SetOptions(merge: true),
      );
    });
  }
}
