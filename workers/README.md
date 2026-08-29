# Tactic Master — IAP Doğrulama Worker'ı

Bu Cloudflare Worker, uygulamanın **tek** server-authoritative parçasıdır: gerçek parayla
elmas satın alındığında, Google Play'den gelen satın almayı sunucu tarafında doğrular ve
elması sadece doğrulama başarılıysa verir. Projenin geri kalanı (cüzdan, paket açma, kupa,
istatistik) Firebase'in ücretsiz Spark planıyla, doğrudan client-Firestore üzerinden çalışıyor
— Blaze/Cloud Functions'a hiç ihtiyaç yok. Sadece bu tek işlem (gerçek para) bağımsız bir
doğrulayıcı gerektiriyor, o yüzden bunu kart istemeyen Cloudflare Workers'ta barındırıyoruz.

Bu kurulumun geri kalanını **siz** yapmanız gerekiyor çünkü kendi hesaplarınızla ilgili
(Cloudflare, Google Cloud, Play Console) — ben sizin adınıza hesap oluşturamam.

## 1. Cloudflare hesabı (kart istemiyor)

1. https://dash.cloudflare.com/sign-up adresinden ücretsiz bir hesap açın.
2. Giriş yaptıktan sonra sol menüden **Workers & Pages**'e tıklayın (bu, ücretsiz
   `*.workers.dev` alt alan adınızı aktifleştirir).

## 2. Wrangler CLI ile giriş yapın

Bu klasörde (`workers/`) şu komutu çalıştırın:

```
npx wrangler login
```

Tarayıcınız açılacak, Cloudflare hesabınızla giriş yapıp yetkilendirin. Bu, `firebase login`
ile tamamen aynı mantıkla çalışır — kart bilgisi istemez.

## 3. GCP servis hesabı oluşturun (Firestore erişimi için)

Bu adım **Blaze gerektirmez** — servis hesabı oluşturmak ücretsiz bir GCP/IAM işlemidir.

1. https://console.cloud.google.com/iam-admin/serviceaccounts?project=tactic-master-4492b
   adresine gidin.
2. **Create Service Account** → bir isim verin (örn. `iap-worker`) → Create and Continue.
3. Rol olarak **Cloud Datastore User** (`roles/datastore.user`) ekleyin → Done.
4. Oluşturduğunuz servis hesabına tıklayın → **Keys** sekmesi → **Add Key** → **Create new
   key** → JSON → indirin. Bu dosyayı **asla** git'e commit etmeyin.

## 4. (Gerçek satın almaları test etmeye hazır olduğunuzda) Play Console bağlantısı

Bu adımı hemen yapmanıza gerek yok — Worker'ı deploy edip kodun çalıştığını görebilirsiniz,
ama gerçek bir satın alma doğrulanamaz ("Purchase could not be verified" hatası alırsınız) ta
ki bunu yapana kadar:

1. Play Console'da uygulamanızın altında **Setup > API access**'e gidin.
2. Adım 3'te oluşturduğunuz servis hesabını bağlayın (aynı e-postayla).
3. Ona **"View financial data, orders, and cancellation survey responses"** iznini verin.
4. `diamonds_small` / `diamonds_medium` / `diamonds_large` product ID'leriyle (bkz.
   `src/diamondCatalog.ts`) tüketilebilir (managed product) uygulama içi ürünler oluşturun.
5. `season_pass_premium` product ID'siyle (bkz. `src/seasonPassCatalog.ts`, Faz 14) **tüketilemez**
   (non-consumable) bir uygulama içi ürün oluşturun — pass sisteminin premium hattı sezon başına
   bir kez satın alınır, elmas paketleri gibi tekrar tekrar tüketilmez.

## 5. Servis hesabı anahtarını Worker'a secret olarak ekleyin

İndirdiğiniz JSON dosyasının **tüm içeriğini** aşağıdaki komuta yapıştırın (dosya yolu değil,
içerik):

```
npx wrangler secret put GOOGLE_SERVICE_ACCOUNT_JSON
```

## 6. Deploy edin

```
npm run deploy
```

Komut size şuna benzer bir URL verecek: `https://tactic-master-iap.<sizin-subdomain>.workers.dev`

## 7. Flutter uygulamasına URL'i bildirin

`lib/features/shop/data/wallet_reward_config.dart` içindeki `iapWorkerBaseUrl` sabitini,
7. adımda aldığınız gerçek URL ile güncelleyin (ya da build sırasında
`--dart-define=IAP_WORKER_BASE_URL=https://...` verin).

## Test etme

```
npm run dev
```

ile yerel olarak çalıştırıp `curl -X POST http://localhost:8787/validateIapReceipt` ile
(geçerli bir Firebase ID token ve gerçek bir Play purchaseToken olmadan) en azından 401/400
gibi beklenen hataları aldığınızı doğrulayabilirsiniz — gerçek bir satın alma testi için
Play Console'un test hesapları/lisans test kullanıcıları özelliğini kullanmanız gerekir.
