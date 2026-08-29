// EN: Cloud Functions entry point. Left empty on purpose: this project
//     runs on Firebase's free Spark plan (project constraint — no billing
//     account will be attached), and Cloud Functions of any kind require
//     the Blaze plan even at zero usage (Google's infra requirement, since
//     2nd-gen functions run on Cloud Run/Cloud Build, which gate on a
//     billing account regardless of actual cost). Every server-authoritative
//     piece this project needs was redesigned around that constraint (see
//     firestore.rules and lib/features/shop's header comments): most
//     economy logic moved to client+Firestore (matching the trust model
//     already used for tactics/statsOffline/trophies), and the one thing
//     that genuinely can't be done without a trusted third party — real-
//     money Google Play purchase verification — moved to a Cloudflare
//     Worker (see workers/README.md) instead, since Cloudflare's free tier
//     doesn't require a payment method on file.
// TR: Cloud Functions giriş noktası. Bilerek boş bırakıldı: bu proje
//     Firebase'in ücretsiz Spark planında çalışıyor (proje kısıtı — bir
//     faturalandırma hesabı asla bağlanmayacak) ve Cloud Functions'ın her
//     türü, kullanım sıfır olsa bile Blaze plan gerektiriyor (Google'ın
//     altyapı gereksinimi, çünkü 2. nesil fonksiyonlar Cloud Run/Cloud
//     Build üzerinde çalışır, bunlar kullanımdan bağımsız bir
//     faturalandırma hesabı ister). Bu projenin ihtiyaç duyduğu her
//     server-authoritative parça bu kısıta göre yeniden tasarlandı (bkz.
//     firestore.rules ve lib/features/shop'un başlık yorumları): ekonomi
//     mantığının çoğu client+Firestore'a taşındı (taktik/statsOffline/
//     kupalar için zaten kullanılan güven modeliyle aynı), ve gerçekten
//     güvenilir bir üçüncü taraf olmadan yapılamayacak tek şey — gerçek
//     parayla Google Play satın alma doğrulaması — bunun yerine bir
//     Cloudflare Worker'a taşındı (bkz. workers/README.md), çünkü
//     Cloudflare'in ücretsiz katmanı bir ödeme yöntemi istemiyor.
