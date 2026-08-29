// EN: Client side of Faz 16's online mode. [joinQueue] calls the
//     Cloudflare Worker's POST /joinOnlineQueue (see workers/src/
//     onlineMatchmaking.ts) — the ONE network call this feature makes
//     outside Firestore, same reasoning as ShopRepository.claimIapPurchase:
//     matchmaking has to be server-authoritative (two clients can't safely
//     agree between themselves who else is waiting, or compute a result
//     both sides trust) the same way a real-money purchase does. No new
//     domain model was written for an online result: the Worker writes
//     clubs/{clubId}/onlineMatchHistory/{matchId} in EXACTLY the field
//     shape MatchResult.toFirestoreMap() already produces (see
//     onlineMatchmaking.ts's matchHistoryWrite), so MatchResult.
//     fromFirestore reads it with zero changes and the existing
//     FixtureDetailScreen renders it unmodified — an online match result
//     just has an empty `events` list (project doc: online matches are
//     never watched live minute-by-minute, so there was never anything to
//     put in that list).
// TR: Faz 16'nın online modunun client tarafı. [joinQueue], Cloudflare
//     Worker'ın POST /joinOnlineQueue'sunu çağırır (bkz. workers/src/
//     onlineMatchmaking.ts) — bu feature'ın Firestore dışında yaptığı TEK
//     ağ çağrısı, ShopRepository.claimIapPurchase ile aynı gerekçe:
//     eşleştirmenin server-authoritative olması gerekir (iki client
//     birbirleriyle başka kimin beklediği konusunda ya da her iki tarafın
//     da güvendiği bir sonucu hesaplama konusunda güvenle anlaşamaz) —
//     tıpkı gerçek bir para satın alması gibi. Bir online sonuç için yeni
//     bir domain modeli yazılmadı: Worker, clubs/{clubId}/
//     onlineMatchHistory/{matchId}'i TAM OLARAK MatchResult.
//     toFirestoreMap()'in zaten ürettiği alan şeklinde yazar (bkz.
//     onlineMatchmaking.ts'in matchHistoryWrite'ı), bu yüzden MatchResult.
//     fromFirestore bunu hiç değişiklik yapmadan okur ve mevcut
//     FixtureDetailScreen değiştirilmeden render eder — bir online maç
//     sonucunun sadece boş bir `events` listesi vardır (proje dokümanı:
//     online maçlar asla dakika dakika canlı izlenmez, bu yüzden o listeye
//     koyulacak hiçbir şey hiç olmadı).
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

import '../../match/domain/models/match_result.dart';
import '../../match/domain/models/match_stats.dart';
import '../../shop/data/wallet_reward_config.dart' show iapWorkerBaseUrl;

class OnlineQueueException implements Exception {
  OnlineQueueException(this.message);
  final String message;
}

/// EN: The Worker's immediate response to /joinOnlineQueue — either a
/// ready-to-show result (this club triggered the pairing) or a plain
/// "you're waiting now" acknowledgement (see this file's header for how
/// the ALREADY-waiting side instead learns it got matched).
/// TR: Worker'ın /joinOnlineQueue'ya anlık yanıtı — ya gösterilmeye hazır
/// bir sonuç (bu kulüp eşleşmeyi tetikledi) ya da düz bir "artık
/// bekliyorsun" onayı (ZATEN bekleyen tarafın eşleştiğini bunun yerine
/// nasıl öğrendiği için bu dosyanın başlığına bakın).
class JoinQueueOutcome {
  const JoinQueueOutcome({required this.matched, this.result});

  factory JoinQueueOutcome.fromJson(Map<String, dynamic> json) {
    if (json['matched'] != true) return const JoinQueueOutcome(matched: false);
    return JoinQueueOutcome(
      matched: true,
      result: MatchResult(
        opponentName: json['opponentName'] as String,
        homeScore: json['homeScore'] as int,
        awayScore: json['awayScore'] as int,
        events: const [],
        stats: MatchStats.fromMap(json['stats'] as Map<String, dynamic>),
        playedAt: DateTime.now(),
      ),
    );
  }

  final bool matched;
  final MatchResult? result;
}

class OnlineMatchRepository {
  OnlineMatchRepository({FirebaseFirestore? firestore, http.Client? httpClient})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _httpClient = httpClient ?? http.Client();

  final FirebaseFirestore _firestore;
  final http.Client _httpClient;

  Future<JoinQueueOutcome> joinQueue({
    required String idToken,
    required String clubName,
    required int squadAverageRating,
    required String leagueTypeCode,
  }) async {
    final response = await _httpClient.post(
      Uri.parse('$iapWorkerBaseUrl/joinOnlineQueue'),
      headers: {
        'Authorization': 'Bearer $idToken',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'clubName': clubName,
        'squadAverageRating': squadAverageRating,
        'leagueTypeCode': leagueTypeCode,
      }),
    );

    if (response.statusCode != 200) {
      throw OnlineQueueException('Worker returned ${response.statusCode}: ${response.body}');
    }

    return JoinQueueOutcome.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// EN: True while [clubId] still has a waiting queue entry — used by the
  /// queue screen to detect the club got matched (the Worker deletes the
  /// matched side's queue doc as part of the same commit that writes the
  /// result, see onlineMatchmaking.ts's tryPairAndSimulate) WITHOUT the
  /// waiting club having made a second HTTP call itself.
  /// TR: [clubId]'nin hâlâ bekleyen bir kuyruk girdisi olduğu sürece true —
  /// kulübün eşleştiğini tespit etmek için kuyruk ekranı tarafından
  /// kullanılır (Worker, eşleşen tarafın kuyruk dokümanını sonucu yazan
  /// aynı commit'in bir parçası olarak siler, bkz. onlineMatchmaking.ts'in
  /// tryPairAndSimulate'i) bekleyen kulübün kendisi ikinci bir HTTP çağrısı
  /// yapmadan.
  Stream<bool> watchIsQueued(String clubId) {
    return _firestore
        .collection('onlineMatchmakingQueue')
        .doc(clubId)
        .snapshots()
        .map((doc) => doc.exists);
  }

  /// EN: The most recently played online match, if any — the queue
  /// screen's fallback signal for "matched while waiting" (paired with
  /// [watchIsQueued] going false): compare a newly-emitted doc's id against
  /// the one seen right before queuing.
  /// TR: Varsa en son oynanan online maç — kuyruk ekranının "beklerken
  /// eşleşti" için yedek sinyali ([watchIsQueued]'in false olmasıyla
  /// birlikte): yeni yayılan bir dokümanın id'sini kuyruğa girmeden hemen
  /// önce görülenle karşılaştırın.
  Stream<(String matchId, MatchResult result)?> watchLatestOnlineMatch(String clubId) {
    return _firestore
        .collection('clubs')
        .doc(clubId)
        .collection('onlineMatchHistory')
        .orderBy('playedAt', descending: true)
        .limit(1)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) return null;
      final doc = snapshot.docs.first;
      return (doc.id, MatchResult.fromFirestore(doc.data()));
    });
  }

  Future<void> leaveQueue(String clubId) {
    return _firestore.collection('onlineMatchmakingQueue').doc(clubId).delete();
  }
}
