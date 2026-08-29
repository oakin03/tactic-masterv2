// EN: Client-side pack opening (project doc section 9 — gacha). Runs
//     entirely on-device rather than as a Cloud Function: this project has
//     no Blaze billing account (see functions/src/index.ts's header
//     comment), so there is no server to hide the RNG/odds from anyway —
//     a decompiled client could read packOdds either way, so nothing is
//     actually lost by rolling here. What still matters is atomicity: the
//     wallet deduction, the new player writes, and the purchase audit
//     record all happen inside one Firestore transaction, so a flaky
//     network mid-open can't leave the wallet debited with no players (or
//     vice versa), and the transaction's read-then-check-then-write of the
//     balance prevents two concurrent opens from double-spending the same
//     currency.
// TR: Client-side paket açma (proje dokümanı bölüm 9 — gacha). Bir Cloud
//     Function yerine tamamen cihaz üzerinde çalışır: bu projenin bir
//     Blaze faturalandırma hesabı yok (bkz. functions/src/index.ts'in
//     başlık yorumu), bu yüzden RNG/oranları zaten gizleyecek bir sunucu
//     yok — decompile edilmiş bir client packOdds'u her halükarda
//     okuyabilir, bu yüzden burada zar atmakla gerçekte kaybedilen bir şey
//     yok. Hâlâ önemli olan atomiklik: cüzdan düşümü, yeni oyuncu
//     yazmaları ve satın alma denetim kaydının hepsi tek bir Firestore
//     transaction'ı içinde olur, böylece açılma sırasında kararsız bir ağ
//     bağlantısı cüzdanı oyuncusuz düşülmüş bırakamaz (ya da tersi), ve
//     transaction'ın oku-sonra-kontrol-et-sonra-yaz akışı iki eşzamanlı
//     açmanın aynı parayı çift harcamasını engeller.
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../club/domain/models/league_type.dart';
import '../../player/domain/models/player.dart';
import '../../player/domain/models/player_position.dart';
import '../../player/domain/name_pool.dart';
import '../../player/domain/player_attribute_generator.dart';
import '../domain/pack_catalog.dart';
import '../domain/models/pack_offer.dart';

class InsufficientBalanceException implements Exception {}

class PackOpeningService {
  PackOpeningService({FirebaseFirestore? firestore, Random? random})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _random = random ?? Random();

  final FirebaseFirestore _firestore;
  final Random _random;

  Future<List<Player>> openPack({
    required String clubId,
    required String packId,
    required LeagueType leagueType,
    int youthAcademyLevel = 1,
  }) async {
    final pack = packsCatalog.firstWhere((p) => p.id == packId);
    final tiers = packOddsByLeague[leagueType]!;
    final rolledPlayers =
        List.generate(pack.size, (_) => _rollPlayer(tiers, packId, youthAcademyLevel));
    final walletField = pack.currency == PackCurrency.diamonds ? 'diamonds' : 'softCurrency';

    final clubRef = _firestore.collection('clubs').doc(clubId);
    final walletRef = clubRef.collection('wallet').doc('current');

    await _firestore.runTransaction((transaction) async {
      final walletSnap = await transaction.get(walletRef);
      final balance = (walletSnap.data()?[walletField] as num?)?.toInt() ?? 0;

      if (balance < pack.cost) {
        throw InsufficientBalanceException();
      }

      // EN: Written as the computed new balance rather than
      //     FieldValue.increment(-pack.cost): the balance was already read
      //     above in this same transaction, so computing the new value
      //     directly is the standard read-then-write transactional
      //     pattern, and avoids relying on increment's interaction with a
      //     merge write inside a transaction.
      // TR: FieldValue.increment(-pack.cost) yerine hesaplanmış yeni
      //     bakiye olarak yazılır: bakiye zaten bu transaction'ın içinde
      //     yukarıda okundu, bu yüzden yeni değeri doğrudan hesaplamak
      //     standart oku-sonra-yaz transaction desenidir, ve increment'in
      //     bir transaction içindeki merge yazmasıyla etkileşimine
      //     güvenmekten kaçınır.
      transaction.set(
        walletRef,
        {walletField: balance - pack.cost},
        SetOptions(merge: true),
      );

      for (final player in rolledPlayers) {
        transaction.set(clubRef.collection('players').doc(), player.toFirestoreMap());
      }

      transaction.set(clubRef.collection('purchases').doc(), {
        'type': 'pack',
        'packId': packId,
        'cost': pack.cost,
        'currency': pack.currency == PackCurrency.diamonds ? 'diamonds' : 'soft',
        'playerNames': rolledPlayers.map((p) => p.name).toList(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    });

    return rolledPlayers;
  }

  Player _rollPlayer(List<RarityTier> tiers, String packId, int youthAcademyLevel) {
    final tier = _pickTier(tiers);
    final spread = tier.maxOverall - tier.minOverall + 1;
    final overallRating = tier.minOverall + _random.nextInt(spread);
    // EN: Faz 18 — Youth Academy's wired effect: each level above 1 adds a
    //     little extra headroom to how high a rolled player's potential can
    //     land, on top of the tier's usual +0-9 spread.
    // TR: Faz 18 — Gençlik Akademisi'nin bağlanmış etkisi: 1'in üzerindeki
    //     her seviye, yuvarlanan bir oyuncunun potansiyelinin ulaşabileceği
    //     tavana, tierin olağan +0-9 yayılımının üzerine biraz ekstra alan
    //     ekler.
    final potential =
        min(99, overallRating + _random.nextInt(10) + (youthAcademyLevel - 1) * 2);
    final position = PlayerPosition.values[_random.nextInt(PlayerPosition.values.length)];

    return Player(
      id: '', // EN/TR: assigned by Firestore on write. / Firestore yazarken atanır.
      name: generateRandomName(_random),
      position: position,
      overallRating: overallRating,
      age: 18 + _random.nextInt(16),
      stamina: 60 + _random.nextInt(26),
      potential: potential,
      level: 1,
      acquiredFromPackId: packId,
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
