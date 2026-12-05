// EN: Reads a club's squad as a live stream, and generates the one-time
//     starter squad a fresh club is seeded with at first-time setup (project
//     doc section 14's onboarding flow needs a non-empty squad for every
//     later screen — tactics, match, etc. — to have something to work with).
//     Client-side by design (project constraint: no Blaze/Cloud Functions,
//     see functions/src/index.ts's header comment) — same trust model as
//     tactics/statsOffline/trophies elsewhere in this project: no online
//     opponent to be unfair to, so a self-edited squad only affects the
//     editor's own single-player games. The exact rating/age/stamina ranges
//     are placeholder values for a brand-new Bronze-league club; per the
//     project plan, the developer owns tuning these numbers later based on
//     playtesting, not the initial pick.
// TR: Bir kulübün kadrosunu canlı bir stream olarak okur ve ilk kurulumda
//     taze bir kulübe bir kerelik başlangıç kadrosu üretir (proje dokümanı
//     bölüm 14'teki onboarding akışının, sonraki her ekranın — taktik, maç
//     vb. — üzerinde çalışabileceği boş olmayan bir kadroya ihtiyacı var).
//     Bilerek client-side (proje kısıtı: Blaze/Cloud Functions yok, bkz.
//     functions/src/index.ts'in başlık yorumu) — bu projedeki tactics/
//     statsOffline/trophies ile aynı güven modeli: haksızlık edilecek bir
//     online rakip yok, bu yüzden kendi kadrosunu düzenleyen biri sadece
//     kendi tek oyunculu maçlarını etkiler. Buradaki rating/yaş/kondisyon
//     aralıkları yepyeni bir Bronze ligi kulübü için yer tutucu değerlerdir;
//     proje planına göre bu sayıların asıl ince ayarı ilk seçim değil,
//     geliştiricinin playtest sonrası yapacağı iyileştirmedir.
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/models/player.dart';
import '../domain/models/player_position.dart';
import '../domain/name_pool.dart';
import '../domain/player_attribute_generator.dart';
import '../domain/player_growth.dart';

/// EN: (position, count) pairs the starter squad is generated from — 18
/// players covering every position at least once, per squad plan.
/// TR: Başlangıç kadrosunun üretildiği (mevki, adet) çiftleri — her mevkiyi
/// en az bir kez kapsayan 18 oyuncu.
const _starterSquadComposition = <(PlayerPosition, int)>[
  (PlayerPosition.goalkeeper, 2),
  (PlayerPosition.centerBack, 2),
  (PlayerPosition.leftBack, 2),
  (PlayerPosition.rightBack, 2),
  (PlayerPosition.defensiveMidfielder, 1),
  (PlayerPosition.centralMidfielder, 2),
  (PlayerPosition.attackingMidfielder, 1),
  (PlayerPosition.leftMidfielder, 1),
  (PlayerPosition.rightMidfielder, 1),
  (PlayerPosition.leftWinger, 1),
  (PlayerPosition.rightWinger, 1),
  (PlayerPosition.striker, 2),
];

class SquadRepository {
  SquadRepository({FirebaseFirestore? firestore, Random? random})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _random = random ?? Random();

  final FirebaseFirestore _firestore;
  final Random _random;

  Stream<List<Player>> watchSquad(String clubId) {
    return _firestore
        .collection('clubs')
        .doc(clubId)
        .collection('players')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Player.fromFirestore(doc.id, doc.data()))
            .toList());
  }

  /// EN: Updates career totals (Faz 12 — player profile overlay) AND Faz
  /// 18's growth/xp for the player's own squad after a match: +1 appearance
  /// for everyone who started, goals/yellow/red counts tallied from that
  /// match's events, and [matchAppearanceXp] (+[matchWinBonusXp] on a win)
  /// of growth xp run through [applyXp] — the fix for the reported bug that
  /// a freshly-generated player's rating never moved for the rest of the
  /// game (see player_growth.dart's header). Only ever called with ids from
  /// the player's own club (the opponent squad's ephemeral 'opponent_N' ids
  /// have no matching document here). Reads each player first (needed to
  /// compute growth, which depends on their current xp/rating/potential/
  /// attributes) rather than blind FieldValue.increment — an extra read per
  /// starter is a small, one-time-per-match cost, and there's no concurrent
  /// writer to race against in this single-player game.
  /// TR: Bir maçtan sonra oyuncunun kendi kadrosu için kariyer toplamlarını
  /// VE Faz 18'in gelişim/xp'sini günceller (Faz 12 — oyuncu profil
  /// overlay'i): forma giyen herkese +1 maç, o maçın olaylarından toplanan
  /// gol/sarı/kırmızı sayıları, ve [applyXp] üzerinden geçirilen
  /// [matchAppearanceXp] (galibiyette +[matchWinBonusXp]) gelişim xp'si —
  /// yeni üretilmiş bir oyuncunun ratinginin oyunun geri kalanında hiç
  /// değişmemesi bildirilen hatasının düzeltmesi (bkz. player_growth.dart'ın
  /// başlığı). Sadece oyuncunun kendi kulübünden id'lerle çağrılır (rakip
  /// kadronun geçici 'opponent_N' id'lerinin burada karşılık gelen bir
  /// dokümanı yoktur). Önce her oyuncuyu okur (gelişimi hesaplamak için
  /// gerekli, ki bu onların mevcut xp/rating/potential/özelliklerine
  /// bağlıdır) kör bir FieldValue.increment yerine — her başlangıç 11'i
  /// oyuncusu için ekstra bir okuma, maç başına küçük, bir kerelik bir
  /// maliyet, ve bu tek oyunculu oyunda yarışacak eşzamanlı bir yazıcı yok.
  Future<void> recordCareerStatsForMatch(
    String clubId, {
    required List<String> appearedPlayerIds,
    required Map<String, int> goalsByPlayerId,
    required Map<String, int> yellowCardsByPlayerId,
    required Map<String, int> redCardsByPlayerId,
    bool won = false,
  }) async {
    if (appearedPlayerIds.isEmpty) return;
    final playersCollection =
        _firestore.collection('clubs').doc(clubId).collection('players');

    final snapshots = await Future.wait(
      appearedPlayerIds.map((id) => playersCollection.doc(id).get()),
    );
    final matchXp = matchAppearanceXp + (won ? matchWinBonusXp : 0);
    final batch = _firestore.batch();

    for (final snapshot in snapshots) {
      final data = snapshot.data();
      if (data == null) continue;
      final playerId = snapshot.id;
      final player = Player.fromFirestore(playerId, data);
      final grown = applyXp(player, matchXp, _random);
      final updated = grown.player.copyWith(
        careerAppearances: player.careerAppearances + 1,
        careerGoals: player.careerGoals + (goalsByPlayerId[playerId] ?? 0),
        careerYellowCards: player.careerYellowCards + (yellowCardsByPlayerId[playerId] ?? 0),
        careerRedCards: player.careerRedCards + (redCardsByPlayerId[playerId] ?? 0),
      );
      batch.set(playersCollection.doc(playerId), updated.toFirestoreMap());
    }

    await batch.commit();
  }

  Future<void> seedStarterSquad(String clubId) async {
    final playersCollection =
        _firestore.collection('clubs').doc(clubId).collection('players');
    final batch = _firestore.batch();

    for (final player in _generateStarterSquad()) {
      batch.set(playersCollection.doc(), player.toFirestoreMap());
    }

    await batch.commit();
  }

  List<Player> _generateStarterSquad() {
    final players = <Player>[];

    for (final (position, count) in _starterSquadComposition) {
      for (var i = 0; i < count; i++) {
        players.add(_generatePlayer(position));
      }
    }

    return players;
  }

  Player _generatePlayer(PlayerPosition position) {
    final overallRating = 55 + _random.nextInt(14); // 55-68
    final potential =
        min(99, overallRating + _random.nextInt(16)); // +0-15, capped

    return Player(
      id: '', // EN/TR: assigned by Firestore on write. / Firestore yazarken atanır.
      name: generateRandomName(_random),
      position: position,
      overallRating: overallRating,
      age: 18 + _random.nextInt(16), // 18-33
      stamina: 60 + _random.nextInt(26), // 60-85
      potential: potential,
      level: 1,
      attributes: generateAttributes(
        position: position,
        overallRating: overallRating,
        random: _random,
      ),
    );
  }
}
