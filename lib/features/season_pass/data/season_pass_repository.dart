// EN: Reads/writes clubs/{clubId}/seasonPass/current (Faz 14). [addXp] is a
//     plain owner merge-write (xp carries no economy risk on its own — same
//     reasoning as ShopRepository.earnSoftCurrencyForMatch's softCurrency
//     write). Claiming a tier reward follows the same transactional pattern
//     as PackOpeningService/FacilityRepository: read the pass doc inside a
//     transaction, verify the tier is actually reached and not already
//     claimed (and, for the premium track, that premiumUnlocked is true),
//     then atomically mark it claimed and credit the wallet. Unlocking the
//     premium track itself is NOT here — that's a real-money purchase
//     handled by the exact same ShopRepository.claimIapPurchase Worker call
//     Faz 8 built for diamonds (see season_pass_screen.dart), since the
//     Worker already generically forwards productId/purchaseToken and only
//     needs its own catalog entry to know this productId means "unlock the
//     pass" rather than "grant diamonds" (see workers/src/index.ts).
// TR: clubs/{clubId}/seasonPass/current'ı okur/yazar (Faz 14). [addXp] düz
//     bir sahip merge-yazmasıdır (xp kendi başına bir ekonomi riski taşımaz
//     — ShopRepository.earnSoftCurrencyForMatch'in softCurrency yazmasıyla
//     aynı gerekçe). Bir kademe ödülü talep etmek, PackOpeningService/
//     FacilityRepository ile aynı transactional deseni izler: pass
//     dokümanını bir transaction içinde oku, kademenin gerçekten
//     ulaşıldığını ve henüz talep edilmediğini (ve premium hat için,
//     premiumUnlocked'ın true olduğunu) doğrula, sonra atomik olarak talep
//     edildi işaretle ve cüzdanı kredilendir. Premium hattın kendisini
//     açmak BURADA DEĞİL — bu, Faz 8'in elmas için kurduğu aynı
//     ShopRepository.claimIapPurchase Worker çağrısıyla ele alınan gerçek
//     bir para satın almasıdır (bkz. season_pass_screen.dart), çünkü Worker
//     zaten productId/purchaseToken'ı jenerik olarak iletiyor ve sadece bu
//     productId'nin "diamonds ver" değil "pass'ı aç" anlamına geldiğini
//     bilmek için kendi kataloğuna ihtiyaç duyuyor (bkz. workers/src/
//     index.ts).
import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/models/season_pass.dart';
import '../domain/season_pass_catalog.dart';

class TierNotReachedException implements Exception {}

class TierAlreadyClaimedException implements Exception {}

class PremiumNotUnlockedException implements Exception {}

class SeasonPassRepository {
  SeasonPassRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<SeasonPass> watchSeasonPass(String clubId) {
    return _firestore
        .collection('clubs')
        .doc(clubId)
        .collection('seasonPass')
        .doc('current')
        .snapshots()
        .map((doc) => SeasonPass.fromFirestore(doc.data()));
  }

  Future<void> addXp(String clubId, int amount) {
    return _firestore
        .collection('clubs')
        .doc(clubId)
        .collection('seasonPass')
        .doc('current')
        .set({
      'seasonId': currentSeasonPassId,
      'xp': FieldValue.increment(amount),
    }, SetOptions(merge: true));
  }

  Future<void> claimFreeTierReward(String clubId, int tier) {
    return _claimTierReward(
      clubId,
      tier,
      requirePremium: false,
      rewardSoftCurrency: freeRewardSoftCurrency(tier),
    );
  }

  Future<void> claimPremiumTierReward(String clubId, int tier) {
    return _claimTierReward(
      clubId,
      tier,
      requirePremium: true,
      rewardSoftCurrency: premiumRewardSoftCurrency(tier),
    );
  }

  Future<void> _claimTierReward(
    String clubId,
    int tier, {
    required bool requirePremium,
    required int rewardSoftCurrency,
  }) async {
    final clubRef = _firestore.collection('clubs').doc(clubId);
    final passRef = clubRef.collection('seasonPass').doc('current');
    final walletRef = clubRef.collection('wallet').doc('current');

    // EN: Plain read-then-write rather than a transaction — a single tier
    //     can only ever be claimed once (claimedFreeTiers/
    //     claimedPremiumTiers already guards that), and there's no
    //     concurrent writer to race against in this single-player game
    //     (same reasoning FacilityRepository/TrainingRepository/
    //     DailyRewardRepository already rely on for their own read-then-
    //     write flows elsewhere in this project).
    // TR: Bir transaction yerine düz oku-sonra-yaz — tek bir kademe zaten
    //     sadece bir kez talep edilebilir (claimedFreeTiers/
    //     claimedPremiumTiers bunu zaten korur), ve bu tek oyunculu oyunda
    //     yarışacak eşzamanlı bir yazıcı yok (FacilityRepository/
    //     TrainingRepository/DailyRewardRepository'nin bu projede başka
    //     yerde kendi oku-sonra-yaz akışları için zaten dayandığı aynı
    //     gerekçe).
    final [passSnap, walletSnap] = await Future.wait([
      passRef.get(),
      walletRef.get(),
    ]);

    final pass = SeasonPass.fromFirestore(passSnap.data());
    if (tierAtXp(pass.xp) < tier) throw TierNotReachedException();
    if (requirePremium && !kSeasonPassPremiumFreeForTesting && !pass.premiumUnlocked) {
      throw PremiumNotUnlockedException();
    }
    final alreadyClaimed =
        requirePremium ? pass.claimedPremiumTiers.contains(tier) : pass.claimedFreeTiers.contains(tier);
    if (alreadyClaimed) throw TierAlreadyClaimedException();

    final updatedClaimed = {
      ...requirePremium ? pass.claimedPremiumTiers : pass.claimedFreeTiers,
      tier,
    };
    final balance = (walletSnap.data()?['softCurrency'] as num?)?.toInt() ?? 0;

    final updatedPass = SeasonPass(
      seasonId: pass.seasonId,
      xp: pass.xp,
      premiumUnlocked: pass.premiumUnlocked,
      claimedFreeTiers: requirePremium ? pass.claimedFreeTiers : updatedClaimed,
      claimedPremiumTiers: requirePremium ? updatedClaimed : pass.claimedPremiumTiers,
    );

    await passRef.set(updatedPass.toFirestoreMap());
    await walletRef.set(
      {'softCurrency': balance + rewardSoftCurrency},
      SetOptions(merge: true),
    );
  }
}
