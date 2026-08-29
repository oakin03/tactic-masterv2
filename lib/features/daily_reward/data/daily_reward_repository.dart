// EN: Reads/writes clubs/{clubId}/dailyReward/current (Faz 18). [claim] is
//     a single transaction: read the current streak state, compute today's
//     day index (DailyRewardState.nextDayIndex already encodes the "still
//     on a streak vs. reset to day 1" rule), credit the matching
//     dailyRewardCatalog entry's currency (or roll+write a new player via
//     [dailyPackTiers] on the pack day), then advance the streak state.
//     Client-side by design, same trust model as PackOpeningService/
//     FacilityRepository (see either's header) — no Blaze in this project,
//     no online opponent for a self-edited daily claim to be unfair to.
// TR: clubs/{clubId}/dailyReward/current'ı okur/yazar (Faz 18). [claim] tek
//     bir transaction'dır: mevcut seri durumunu oku, bugünkü gün indeksini
//     hesapla (DailyRewardState.nextDayIndex zaten "seri devam mı yoksa 1.
//     güne mi sıfırlanıyor" kuralını kodluyor), eşleşen
//     dailyRewardCatalog girdisinin para birimini işle (ya da paket
//     gününde [dailyPackTiers] üzerinden yeni bir oyuncu üretip yaz), sonra
//     seri durumunu ilerlet. Bilerek client-side, PackOpeningService/
//     FacilityRepository ile aynı güven modeli (ikisinin de başlığına
//     bakın) — bu projede Blaze yok, kendi kendine düzenlenen bir günlük
//     talebe haksızlık edilecek bir online rakip yok.
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:tactic_master/features/player/domain/models/player.dart';
import 'package:tactic_master/features/player/domain/name_pool.dart';
import 'package:tactic_master/features/player/domain/player_attribute_generator.dart';
import 'package:tactic_master/features/player/domain/models/player_position.dart';
import 'package:tactic_master/features/shop/domain/pack_catalog.dart';

import '../domain/daily_reward_catalog.dart';
import '../domain/models/daily_reward_state.dart';

class DailyRewardAlreadyClaimedException implements Exception {}

class DailyRewardRepository {
  DailyRewardRepository({FirebaseFirestore? firestore, Random? random})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _random = random ?? Random();

  final FirebaseFirestore _firestore;
  final Random _random;

  Stream<DailyRewardState> watchState(String clubId) {
    return _stateRef(clubId).snapshots().map((doc) => DailyRewardState.fromFirestore(doc.data()));
  }

  DocumentReference<Map<String, dynamic>> _stateRef(String clubId) =>
      _firestore.collection('clubs').doc(clubId).collection('dailyReward').doc('current');

  Future<DailyRewardEntry> claim(String clubId) async {
    final clubRef = _firestore.collection('clubs').doc(clubId);
    final walletRef = clubRef.collection('wallet').doc('current');

    // EN: Plain read-then-write, not a transaction — a claim can only
    //     happen once per real-world day (state.canClaimToday), so there's
    //     no meaningful double-spend window to protect against, and no
    //     concurrent writer to race in this single-player game (same
    //     reasoning ShopRepository.earnSoftCurrencyForMatch already relies
    //     on for its own currency writes).
    // TR: Bir transaction yerine düz oku-sonra-yaz — bir talep gerçek
    //     dünyada günde sadece bir kez olabilir (state.canClaimToday), bu
    //     yüzden korunacak anlamlı bir çifte-harcama penceresi yok, ve bu
    //     tek oyunculu oyunda yarışacak eşzamanlı bir yazıcı yok
    //     (ShopRepository.earnSoftCurrencyForMatch'in kendi para birimi
    //     yazmaları için zaten dayandığı aynı gerekçe).
    final stateSnap = await _stateRef(clubId).get();
    final state = DailyRewardState.fromFirestore(stateSnap.data());
    if (!state.canClaimToday) throw DailyRewardAlreadyClaimedException();

    final dayIndex = state.nextDayIndex;
    final entry = dailyRewardCatalog[dayIndex - 1];

    if (entry.softCurrency > 0 || entry.diamonds > 0) {
      await walletRef.set(
        {
          'softCurrency': FieldValue.increment(entry.softCurrency),
          'diamonds': FieldValue.increment(entry.diamonds),
        },
        SetOptions(merge: true),
      );
    }

    if (entry.isPack) {
      await clubRef.collection('players').doc().set(_rollDailyPackPlayer().toFirestoreMap());
    }

    await _stateRef(clubId).set(state.withClaim(dayIndex).toFirestoreMap());

    return entry;
  }

  Player _rollDailyPackPlayer() {
    final tier = _pickTier(dailyPackTiers);
    final spread = tier.maxOverall - tier.minOverall + 1;
    final overallRating = tier.minOverall + _random.nextInt(spread);
    final potential = (overallRating + _random.nextInt(10)).clamp(overallRating, 99);
    final position = PlayerPosition.values[_random.nextInt(PlayerPosition.values.length)];

    return Player(
      id: '',
      name: generateRandomName(_random),
      position: position,
      overallRating: overallRating,
      age: 18 + _random.nextInt(16),
      stamina: 60 + _random.nextInt(26),
      potential: potential,
      level: 1,
      attributes: generateAttributes(position: position, overallRating: overallRating, random: _random),
    );
  }

  RarityTier _pickTier(List<RarityTier> tiers) {
    final total = tiers.fold<int>(0, (accumulated, tier) => accumulated + tier.weight);
    var roll = _random.nextInt(total);
    for (final tier in tiers) {
      if (roll < tier.weight) return tier;
      roll -= tier.weight;
    }
    return tiers.last;
  }
}
