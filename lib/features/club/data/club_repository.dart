// EN: Reads the current user's club document as a live stream, for the home
//     dashboard and any other screen that needs to react to club changes
//     (name, league) in real time.
// TR: Mevcut kullanıcının kulüp dokümanını canlı bir stream olarak okur; ana
//     sayfa dashboard'u ve kulüp değişikliklerine (isim, lig) gerçek zamanlı
//     tepki vermesi gereken diğer ekranlar için kullanılır.
import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/models/club.dart';

class ClubRepository {
  ClubRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<Club?> watchClub(String uid) {
    return _firestore
        .collection('clubs')
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? Club.fromFirestore(doc.id, doc.data()!) : null);
  }
}
