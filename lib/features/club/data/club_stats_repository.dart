// EN: Reads/increments the club's aggregate offline/online stats (project
//     doc section 7 — kept as separate documents, not derived from match
//     history, so promotion-time history wipes don't lose the running
//     totals). Online stats are read-only from the client (see
//     firestore.rules) since no online match path exists yet — this simply
//     returns zero until a Cloud Function starts writing them.
// TR: Kulübün toplu offline/online istatistiklerini okur/artırır (proje
//     dokümanı bölüm 7 — maç geçmişinden türetilmek yerine ayrı dokümanlar
//     olarak tutulur, böylece terfi anındaki geçmiş silmeleri çalışan
//     toplamları kaybetmez). Online istatistikler client'tan salt okunurdur
//     (bkz. firestore.rules) çünkü henüz bir online maç yolu yok — bir Cloud
//     Function bunları yazmaya başlayana kadar bu sadece sıfır döner.
import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/models/club_stats.dart';

class ClubStatsRepository {
  ClubStatsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<ClubStats> watchOfflineStats(String clubId) => _watch(clubId, 'statsOffline');

  Stream<ClubStats> watchOnlineStats(String clubId) => _watch(clubId, 'statsOnline');

  Stream<ClubStats> _watch(String clubId, String collection) {
    return _firestore
        .collection('clubs')
        .doc(clubId)
        .collection(collection)
        .doc('current')
        .snapshots()
        .map((doc) => ClubStats.fromFirestore(doc.data()));
  }

  Future<void> recordOfflineMatchResult(
    String clubId, {
    required bool won,
    required bool drew,
    required int goalsFor,
    required int goalsAgainst,
  }) {
    final docRef = _firestore
        .collection('clubs')
        .doc(clubId)
        .collection('statsOffline')
        .doc('current');

    return docRef.set({
      'totalMatches': FieldValue.increment(1),
      'wins': FieldValue.increment(won ? 1 : 0),
      'draws': FieldValue.increment(drew ? 1 : 0),
      'losses': FieldValue.increment(!won && !drew ? 1 : 0),
      'goalsFor': FieldValue.increment(goalsFor),
      'goalsAgainst': FieldValue.increment(goalsAgainst),
    }, SetOptions(merge: true));
  }
}
