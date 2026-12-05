# Tactic Master

Türkçe bir futbol menajerlik oyunu. Flutter + Firebase (Spark/ücretsiz plan) + tek bir
Cloudflare Worker (sadece gerçek para doğrulaması için — bkz. `workers/README.md`).

## Kurulum notları (hesabınızla ilgili, elle yapılması gereken adımlar)

### 1. Cloudflare Worker (gerçek parayla elmas satın alma)

`workers/README.md`'deki adımları izleyin: Cloudflare hesabı (kart istemez), bir GCP servis
hesabı, ve (gerçek satın almaları test etmeye hazır olduğunuzda) Play Console bağlantısı.
Worker deploy edildikten sonra URL'ini
`lib/features/shop/data/wallet_reward_config.dart`'taki `iapWorkerBaseUrl`'e yazın.

### 2. Firebase App Check (Faz 9 — güvenlik sertleştirme)

Debug build'ler (emülatör/gerçek cihazda `flutter run`) App Check'in **debug provider**'ını
kullanır. Bunu tamamen çalışır hale getirmek için:

1. **Önce App Check API'sini etkinleştirin** (ücretsiz, Blaze gerekmez — sadece bir GCP API
   açma işlemi):
   https://console.developers.google.com/apis/api/firebaseappcheck.googleapis.com/overview?project=353418587223
   adresinde **Enable**'a tıklayın. Bu yapılmadan uygulama şu hatayı loglar: "Firebase App
   Check API has not been used in project ... or it is disabled" ve her token isteği
   placeholder bir token'a düşer (Firestore erişimini bloklamaz, sadece App Check'i
   işlevsiz bırakır).
2. Firestore'da App Check enforcement'ı açmadan önce, her yeni debug build'in konsola
   yazdırdığı debug token'ı Firebase Console'a eklemeniz gerekir: uygulamayı çalıştırın,
   logcat'te `Enter this debug secret into the allow list...` satırını bulun (Flutter/Android
   SDK bunu otomatik yazdırır).
3. https://console.firebase.google.com/project/tactic-master-4492b/appcheck adresinde
   uygulamanızı seçin → **Manage debug tokens** → token'ı yapıştırın.
4. Uygulama Play Store'a yayınlandığında `lib/main.dart`'taki provider zaten otomatik olarak
   **Play Integrity**'ye geçer (`kDebugMode` kontrolü) — ek bir kod değişikliği gerekmez.
5. Ancak App Check **enforcement**'ı (Firestore ayarlarından "Enforce" anahtarı) sadece siz
   yukarıdaki adımları tamamladıktan sonra elle açın — önce açarsanız kayıtsız hiçbir client
   (debug token eklenmemiş cihazlar dahil) Firestore'a erişemez.
