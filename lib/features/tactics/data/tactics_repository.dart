// EN: Reads/writes the current user's clubs/{uid}/tactics/current document
//     (chosen formation, slot assignments, auto-substitution timing).
// TR: Mevcut kullanıcının clubs/{uid}/tactics/current dokümanını okur/yazar
//     (seçilen formasyon, slot atamaları, otomatik değişiklik zamanlaması).
import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/models/lineup.dart';

class TacticsRepository {
  TacticsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<Lineup?> watchLineup(String clubId) {
    return _docRef(clubId)
        .snapshots()
        .map((doc) => doc.exists ? Lineup.fromFirestore(doc.data()!) : null);
  }

  Future<void> saveLineup(String clubId, Lineup lineup) {
    return _docRef(clubId).set(lineup.toFirestoreMap());
  }

  DocumentReference<Map<String, dynamic>> _docRef(String clubId) {
    return _firestore
        .collection('clubs')
        .doc(clubId)
        .collection('tactics')
        .doc('current');
  }
}
