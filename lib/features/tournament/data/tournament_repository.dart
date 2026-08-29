// EN: Client side of the Faz 19 online tournament. Two network calls to
//     the Cloudflare Worker (see workers/src/tournament.ts): POST
//     /tournament/register (join this week's bracket) and POST
//     /tournament/advance (the opportunistic "is a phase transition due"
//     poke — called whenever the tournament screen is opened, same pattern
//     as FacilityRepository.resolveDueUpgrades being called from
//     facility_screen.dart, see that file's header for the full "no server
//     cron" rationale). Everything else here is a plain Firestore read —
//     the season/registration/match documents are entirely Worker-written
//     (firestore.rules denies client writes to all of them), so this
//     repository never writes them itself.
//
//     The one thing THIS repository does write is
//     clubs/{clubId}/tournamentRewards/{seasonId} — a small owner-writable
//     marker + the actual reward PLAYER documents it rolls, both via plain
//     read-then-write (never runTransaction) per this project's established
//     Dart-side convention (see FacilityRepository's header for why
//     fake_cloud_firestore's runTransaction is unreliable in this project's
//     test suite, and why "no concurrent writer to race against in this
//     single-player-vs-AI game" makes a transaction unnecessary here
//     anyway — claiming a reward pack is a single club acting on its own
//     data, same as every other client-side economy write in this
//     codebase).
// TR: Faz 19 online turnuvasının client tarafı. Cloudflare Worker'a iki ağ
//     çağrısı (bkz. workers/src/tournament.ts): POST /tournament/register
//     (bu haftanın braket'ine katıl) ve POST /tournament/advance (fırsatçı
//     "bir faz geçişi gerekiyor mu" dürtmesi — turnuva ekranı her
//     açıldığında çağrılır, facility_screen.dart'tan çağrılan
//     FacilityRepository.resolveDueUpgrades ile aynı desen, tam "sunucu
//     cron'u yok" gerekçesi için o dosyanın başlığına bakın). Buradaki her
//     diğer şey düz bir Firestore okumasıdır — sezon/kayıt/maç dokümanları
//     tamamen Worker tarafından yazılır (firestore.rules hepsine client
//     yazmalarını reddeder), bu yüzden bu repository onları asla kendisi
//     yazmaz.
//
//     Bu repository'nin yazdığı TEK şey clubs/{clubId}/tournamentRewards/
//     {seasonId} — küçük, sahip tarafından yazılabilir bir işaretçi + zar
//     attığı gerçek ödül OYUNCU dokümanları, ikisi de bu projenin yerleşik
//     Dart-tarafı geleneğine göre düz oku-sonra-yaz ile (asla
//     runTransaction ile) (fake_cloud_firestore'un runTransaction'ının bu
//     projenin test suite'inde neden güvenilmez olduğu ve "bu tek
//     oyunculu-AI'ya-karşı oyunda yarışacak eşzamanlı bir yazıcı yok"un
//     burada neden zaten bir transaction'ı gereksiz kıldığı için
//     FacilityRepository'nin başlığına bakın — bir ödül paketi talep etmek,
//     bu koddaki her diğer client-side ekonomi yazması gibi, tek bir
//     kulübün kendi verisi üzerinde hareket etmesidir).
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

import '../../shop/data/wallet_reward_config.dart' show iapWorkerBaseUrl;
import '../domain/models/tournament_match.dart';
import '../domain/models/tournament_registration.dart';
import '../domain/models/tournament_season.dart';
import '../domain/tournament_rewards.dart';

class TournamentRegistrationFailedException implements Exception {
  TournamentRegistrationFailedException(this.message);
  final String message;
}

class TournamentRepository {
  TournamentRepository({FirebaseFirestore? firestore, http.Client? httpClient, Random? random})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _httpClient = httpClient ?? http.Client(),
        _random = random ?? Random();

  final FirebaseFirestore _firestore;
  final http.Client _httpClient;
  final Random _random;

  CollectionReference<Map<String, dynamic>> get _seasons => _firestore.collection('tournamentSeasons');

  /// EN: The most recently opened season — the "current cycle" the
  /// tournament screen builds all of its state off of, whether it's still
  /// in registration, actively being played, or just finished.
  /// TR: En son açılmış sezon — turnuva ekranının tüm state'ini üzerine
  /// kurduğu "mevcut döngü", ister hâlâ kayıt aşamasında olsun, ister aktif
  /// olarak oynanıyor olsun, ister az önce bitmiş olsun.
  Future<TournamentSeason?> fetchLatestSeason() async {
    final snapshot = await _seasons.orderBy('registrationOpensAt', descending: true).limit(1).get();
    if (snapshot.docs.isEmpty) return null;
    final doc = snapshot.docs.first;
    return TournamentSeason.fromFirestore(doc.id, doc.data());
  }

  Future<TournamentRegistration?> fetchMyRegistration(String seasonId, String clubId) async {
    final doc = await _seasons.doc(seasonId).collection('registrations').doc(clubId).get();
    final data = doc.data();
    if (data == null) return null;
    return TournamentRegistration.fromFirestore(data);
  }

  /// EN: The furthest match [clubId] appears in for [seasonId] — its
  /// current match if still alive, or its final (losing) match if
  /// eliminated. Two separate queries (clubAId==clubId, clubBId==clubId)
  /// merged client-side, since a club plays at most one match per round
  /// (bounded by totalRounds, at most 14) — cheap even as two round trips.
  /// TR: [clubId]'nin [seasonId] için içinde göründüğü en ileri maç — hâlâ
  /// hayattaysa mevcut maçı, elenmişse final (kaybedilen) maçı. İki ayrı
  /// sorgu (clubAId==clubId, clubBId==clubId) client-side birleştirilir,
  /// çünkü bir kulüp tur başına en fazla bir maç oynar (totalRounds ile
  /// sınırlı, en fazla 14) — iki gidiş-dönüş olarak bile ucuz.
  Future<TournamentMatch?> fetchMyLatestMatch(String seasonId, String clubId) async {
    final matchesRef = _seasons.doc(seasonId).collection('matches');
    final results = await Future.wait([
      matchesRef.where('clubAId', isEqualTo: clubId).get(),
      matchesRef.where('clubBId', isEqualTo: clubId).get(),
    ]);

    final matches = [
      for (final snapshot in results)
        for (final doc in snapshot.docs) TournamentMatch.fromFirestore(doc.id, doc.data()),
    ];
    if (matches.isEmpty) return null;

    matches.sort((a, b) => b.round.compareTo(a.round));
    return matches.first;
  }

  Future<void> registerForTournament({
    required String idToken,
    required String clubName,
    required int squadAverageRating,
  }) async {
    final response = await _httpClient.post(
      Uri.parse('$iapWorkerBaseUrl/tournament/register'),
      headers: {
        'Authorization': 'Bearer $idToken',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'clubName': clubName, 'squadAverageRating': squadAverageRating}),
    );

    if (response.statusCode != 200) {
      throw TournamentRegistrationFailedException('Worker returned ${response.statusCode}: ${response.body}');
    }
  }

  /// EN: The opportunistic advancement poke — see this file's header.
  /// Deliberately swallows any failure: this is a best-effort nudge called
  /// on every screen open, not a user-facing action with its own error
  /// state, and another club's device will eventually succeed in poking it
  /// forward if this one fails (a flaky network, a cold Worker, etc.).
  /// TR: Fırsatçı ilerletme dürtmesi — bkz. bu dosyanın başlığı. Bilerek
  /// her başarısızlığı yutar: bu, her ekran açılışında çağrılan en-iyi-çaba
  /// bir dürtme, kendi hata durumu olan kullanıcıya-görünür bir aksiyon
  /// değil, ve bu başarısız olursa başka bir kulübün cihazı er ya da geç
  /// onu ileri dürtmeyi başaracaktır (kararsız bir ağ, soğuk bir Worker,
  /// vb.).
  Future<void> pokeAdvanceIfDue(String idToken) async {
    try {
      await _httpClient.post(
        Uri.parse('$iapWorkerBaseUrl/tournament/advance'),
        headers: {'Authorization': 'Bearer $idToken'},
      );
    } catch (_) {
      // EN/TR: Best-effort — see this method's header.
    }
  }

  DocumentReference<Map<String, dynamic>> _rewardMarkerRef(String clubId, String seasonId) =>
      _firestore.collection('clubs').doc(clubId).collection('tournamentRewards').doc(seasonId);

  Future<bool> hasClaimedRewardPack(String clubId, String seasonId) async {
    final doc = await _rewardMarkerRef(clubId, seasonId).get();
    return doc.data() != null;
  }

  /// EN: Rolls [reward]'s player pack (reusing rollTournamentRewardPlayer,
  /// itself reusing the exact same generateAttributes/generateRandomName
  /// helpers every other player-roll in this codebase uses — see
  /// tournament_rewards.dart's header) and writes the new player docs plus
  /// the claimed marker. Plain read-then-write, not a transaction — see
  /// this file's header. A no-op if already claimed (checked first so a
  /// double-tap of the claim button can't roll a second pack).
  /// TR: [reward]'ın oyuncu paketinin zarını atar (rollTournamentRewardPlayer'ı
  /// yeniden kullanarak, ki o da bu koddaki her diğer oyuncu zarının
  /// kullandığı aynı generateAttributes/generateRandomName yardımcılarını
  /// yeniden kullanır — bkz. tournament_rewards.dart'ın başlığı) ve yeni
  /// oyuncu dokümanlarını artı talep edildi işaretçisini yazar. Bir
  /// transaction değil, düz oku-sonra-yaz — bkz. bu dosyanın başlığı. Zaten
  /// talep edildiyse no-op (talep butonuna çift dokunmanın ikinci bir paket
  /// zarı atamaması için önce kontrol edilir).
  Future<void> claimRewardPack({
    required String clubId,
    required String seasonId,
    required TournamentReward reward,
  }) async {
    if (await hasClaimedRewardPack(clubId, seasonId)) return;

    final playersRef = _firestore.collection('clubs').doc(clubId).collection('players');
    for (var i = 0; i < reward.packPlayerCount; i++) {
      final player = rollTournamentRewardPlayer(reward, _random);
      await playersRef.add(player.toFirestoreMap());
    }

    await _rewardMarkerRef(clubId, seasonId).set({
      'claimedAt': Timestamp.now(),
      'packPlayerCount': reward.packPlayerCount,
    });
  }
}
