// EN: Reads/writes clubs/{clubId}/leagueSeason/current (Faz 11 — the
//     round-robin season that replaced the old win-count promotion
//     placeholder).
// TR: clubs/{clubId}/leagueSeason/current'ı okur/yazar (Faz 11 — eski
//     galibiyet-sayısı terfi yer tutucusunun yerini alan round-robin
//     sezonu).
import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/models/league_season.dart';

class LeagueSeasonRepository {
  LeagueSeasonRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<LeagueSeason?> watchSeason(String clubId) {
    return _docRef(clubId)
        .snapshots()
        .map((doc) => doc.exists ? LeagueSeason.fromFirestore(doc.data()!) : null);
  }

  Future<LeagueSeason?> getSeason(String clubId) async {
    final doc = await _docRef(clubId).get();
    return doc.exists ? LeagueSeason.fromFirestore(doc.data()!) : null;
  }

  Future<void> saveSeason(String clubId, LeagueSeason season) {
    return _docRef(clubId).set(season.toFirestoreMap());
  }

  DocumentReference<Map<String, dynamic>> _docRef(String clubId) {
    return _firestore.collection('clubs').doc(clubId).collection('leagueSeason').doc('current');
  }
}
