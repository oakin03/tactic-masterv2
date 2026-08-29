// EN: Creates the clubs/{uid} document during first-time setup (project doc
//     section 14 — the club name is asked once and never again).
// TR: İlk kurulum sırasında clubs/{uid} dokümanını oluşturur (proje dokümanı
//     bölüm 14 — kulüp adı sadece bir kez sorulur, bir daha sorulmaz).
import 'package:cloud_firestore/cloud_firestore.dart';

class ClubSetupRepository {
  ClubSetupRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<void> createClub({required String uid, required String name}) async {
    await _firestore.collection('clubs').doc(uid).set({
      'name': name,
      'currentLeague': {'type': 'bronze', 'level': 5},
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
