// EN: Reads/writes played offline matches under
//     clubs/{clubId}/offlineLeagueHistory/{leagueType}_{leagueLevel}/matches
//     (project plan section 2). Faz 11 — this level's history is now wiped
//     at the START of every new round-robin season (LeagueSeasonService),
//     not on a per-3-wins threshold, so it always holds exactly the current
//     season's played matches; [saveOfflineMatch] returns the new doc's id
//     so the season's LeaguePairing can reference it for the fixtures
//     screen's detail view.
// TR: Oynanmış offline maçları clubs/{clubId}/offlineLeagueHistory/
//     {leagueType}_{leagueLevel}/matches altında okur/yazar (proje planı
//     bölüm 2). Faz 11 — bu seviyenin geçmişi artık her yeni round-robin
//     sezonunun BAŞINDA silinir (LeagueSeasonService), 3-galibiyet
//     eşiğinde değil, bu yüzden her zaman tam olarak mevcut sezonun
//     oynanmış maçlarını tutar; [saveOfflineMatch], yeni dokümanın id'sini
//     döner, böylece sezonun LeaguePairing'i fikstür ekranının detay
//     görünümü için buna referans verebilir.
import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/models/match_result.dart';

class MatchHistoryRepository {
  MatchHistoryRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<String> saveOfflineMatch({
    required String clubId,
    required String leagueTypeCode,
    required int leagueLevel,
    required MatchResult result,
  }) async {
    final doc = await _matchesRef(clubId, leagueTypeCode, leagueLevel).add(result.toFirestoreMap());
    return doc.id;
  }

  Future<MatchResult?> getMatch({
    required String clubId,
    required String leagueTypeCode,
    required int leagueLevel,
    required String matchId,
  }) async {
    final doc = await _matchesRef(clubId, leagueTypeCode, leagueLevel).doc(matchId).get();
    final data = doc.data();
    return data == null ? null : MatchResult.fromFirestore(data);
  }

  CollectionReference<Map<String, dynamic>> _matchesRef(
    String clubId,
    String leagueTypeCode,
    int leagueLevel,
  ) {
    return _firestore
        .collection('clubs')
        .doc(clubId)
        .collection('offlineLeagueHistory')
        .doc('${leagueTypeCode}_$leagueLevel')
        .collection('matches');
  }
}
