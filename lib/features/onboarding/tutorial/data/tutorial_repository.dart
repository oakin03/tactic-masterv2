// EN: Marks the users/{uid} profile as having completed onboarding (project
//     doc section 15) — once true, the router's redirect guard never sends
//     the user back to the tutorial. Uses a merge `set()` rather than
//     `update()` — `update()` throws NOT_FOUND if users/{uid} doesn't exist
//     yet, which normally can't happen (AuthService._ensureUserProfile
//     creates it at sign-in, well before onboarding starts) but did happen
//     during manual test-data resets (deleting users/{uid} directly in
//     Firestore without going through /auth again), silently stranding the
//     "Anladım" button in its loading state forever with no error shown.
//     merge:true is resilient to that same class of "the doc isn't there
//     yet for whatever reason" failure without needing to know why.
// TR: users/{uid} profilini onboarding'i tamamlamış olarak işaretler (proje
//     dokümanı bölüm 15) — true olduktan sonra router'ın redirect koruması
//     kullanıcıyı bir daha tutorial'a göndermez. `update()` yerine merge
//     `set()` kullanır — `update()`, users/{uid} henüz yoksa NOT_FOUND
//     fırlatır; bu normalde olamaz (AuthService._ensureUserProfile onu
//     giriş sırasında, onboarding başlamadan çok önce oluşturur) ama elle
//     test verisi sıfırlama sırasında (users/{uid}'i /auth'tan tekrar
//     geçmeden doğrudan Firestore'da silmek) gerçekleşti, "Anladım"
//     butonunu hiçbir hata göstermeden sonsuza kadar yükleniyor durumunda
//     bıraktı. merge:true, sebebi ne olursa olsun aynı "doküman henüz orada
//     değil" hata sınıfına karşı dayanıklıdır.
import 'package:cloud_firestore/cloud_firestore.dart';

class TutorialRepository {
  TutorialRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<void> completeOnboarding(String uid) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .set({'onboardingCompleted': true}, SetOptions(merge: true));
  }
}
