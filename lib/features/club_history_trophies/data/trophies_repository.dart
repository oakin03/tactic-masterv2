// EN: Reads the club's trophy cabinet as a live stream (missing documents —
//     a trophy never won — are filled in as zero-count entries) and
//     increments the offline win count for one trophy (called by
//     LeagueSeasonService when a promotion crosses a league TYPE boundary,
//     project doc section 8.1; Faz 11 — was LeaguePromotionService before
//     the round-robin season system replaced it).
// TR: Kulübün kupa dolabını canlı bir stream olarak okur (eksik dokümanlar
//     — hiç kazanılmamış bir kupa — sıfır sayılı girdiler olarak doldurulur)
//     ve bir kupanın offline kazanma sayısını artırır (bir terfi bir lig
//     TÜRÜ sınırını geçtiğinde LeagueSeasonService tarafından çağrılır,
//     proje dokümanı bölüm 8.1; Faz 11 — round-robin sezon sistemi onun
//     yerini almadan önce LeaguePromotionService'ti).
import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/models/trophy.dart';

class TrophiesRepository {
  TrophiesRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<List<Trophy>> watchTrophies(String clubId) {
    return _firestore
        .collection('clubs')
        .doc(clubId)
        .collection('trophies')
        .snapshots()
        .map((snapshot) {
      final byId = {for (final doc in snapshot.docs) doc.id: doc.data()};
      return TrophyId.values
          .map((id) => Trophy.fromFirestore(id, byId[id.code]))
          .toList();
    });
  }

  Future<void> incrementOfflineTrophy(String clubId, TrophyId id) {
    return _firestore
        .collection('clubs')
        .doc(clubId)
        .collection('trophies')
        .doc(id.code)
        .set({'offlineCount': FieldValue.increment(1)}, SetOptions(merge: true));
  }
}
