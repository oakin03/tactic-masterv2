// EN: Reads/writes clubs/{clubId}/identity/current (crest + home/away
//     kits) — same shape as TacticsRepository (lib/features/tactics/data/
//     tactics_repository.dart). [saveIdentity] is deliberately a plain,
//     unconditional overwrite (not a "create once" guard) so a future paid
//     "change crest/kit" shop feature can call it again later without any
//     repository change — see club_identity.dart's header for why.
// TR: clubs/{clubId}/identity/current'ı (amblem + ev sahibi/deplasman
//     formaları) okur/yazar — TacticsRepository ile aynı şekil (lib/
//     features/tactics/data/tactics_repository.dart). [saveIdentity]
//     bilerek düz, koşulsuz bir üzerine yazmadır ("sadece bir kez oluştur"
//     koruması değil), böylece ileride ücretli bir "amblem/forma değiştir"
//     mağaza özelliği hiçbir repository değişikliği olmadan bunu tekrar
//     çağırabilir — nedeni için club_identity.dart'ın başlığına bakın.
import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/models/club_identity.dart';

class ClubIdentityRepository {
  ClubIdentityRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<ClubIdentity> watchIdentity(String clubId) {
    return _docRef(clubId)
        .snapshots()
        .map((doc) => ClubIdentity.fromFirestore(doc.data()));
  }

  Future<void> saveIdentity(String clubId, ClubIdentity identity) {
    return _docRef(clubId).set(identity.toFirestoreMap());
  }

  DocumentReference<Map<String, dynamic>> _docRef(String clubId) {
    return _firestore
        .collection('clubs')
        .doc(clubId)
        .collection('identity')
        .doc('current');
  }
}
