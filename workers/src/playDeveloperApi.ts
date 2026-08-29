// EN: Verifies a Google Play purchase server-side (project doc section
//     12) — the one check that makes a real-money diamond top-up trustable
//     at all. Requires the GCP service account this Worker authenticates
//     as to have been linked in Play Console (Setup > API access) with
//     "View financial data..." permission for this app; see
//     workers/README.md for that one-time setup the project owner has to
//     do themselves.
// TR: Bir Google Play satın almasını sunucu tarafında doğrular (proje
//     dokümanı bölüm 12) — gerçek parayla elmas yüklemesini güvenilir
//     kılan tek kontrol budur. Bu Worker'ın kimliğini doğruladığı GCP
//     servis hesabının, bu uygulama için Play Console'da (Setup > API
//     access) "View financial data..." izniyle bağlanmış olmasını
//     gerektirir; proje sahibinin kendisinin yapması gereken bu bir
//     kerelik kurulum için bkz. workers/README.md.
import { getGoogleAccessToken } from "./googleAuth";

interface ServiceAccount {
  client_email: string;
  private_key: string;
}

const PLAY_SCOPE = "https://www.googleapis.com/auth/androidpublisher";

export class InvalidPurchaseError extends Error {}

/// EN: Returns normally if the purchase is real, unconsumed, and matches
/// the given productId; throws InvalidPurchaseError otherwise. Also
/// consumes the purchase (marks it used) so it can't be validated twice
/// through the Play API itself, on top of this Worker's own Firestore-
/// side idempotency guard.
/// TR: Satın alma gerçekse, tüketilmemişse ve verilen productId ile
/// eşleşiyorsa normal döner; aksi halde InvalidPurchaseError fırlatır.
/// Ayrıca satın almayı tüketir (kullanıldı olarak işaretler), böylece bu
/// Worker'ın kendi Firestore tarafı idempotency korumasının üstüne, Play
/// API'sinin kendisi üzerinden de iki kez doğrulanamaz.
export async function verifyAndConsumePlayPurchase({
  serviceAccount,
  packageName,
  productId,
  purchaseToken,
}: {
  serviceAccount: ServiceAccount;
  packageName: string;
  productId: string;
  purchaseToken: string;
}): Promise<void> {
  const accessToken = await getGoogleAccessToken(serviceAccount, [PLAY_SCOPE]);
  const base = `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${packageName}/purchases/products/${productId}/tokens/${purchaseToken}`;

  const getResponse = await fetch(base, {
    headers: { Authorization: `Bearer ${accessToken}` },
  });

  if (!getResponse.ok) {
    throw new InvalidPurchaseError(`Play API get failed: ${getResponse.status} ${await getResponse.text()}`);
  }

  const purchase = (await getResponse.json()) as { purchaseState?: number };

  // EN: purchaseState 0 == "purchased" (Play Developer API docs).
  // TR: purchaseState 0 == "satın alındı" (Play Developer API dökümanları).
  if (purchase.purchaseState !== 0) {
    throw new InvalidPurchaseError("Purchase is not in a valid state");
  }

  const consumeResponse = await fetch(`${base}:consume`, {
    method: "POST",
    headers: { Authorization: `Bearer ${accessToken}` },
  });

  if (!consumeResponse.ok) {
    throw new InvalidPurchaseError(`Play API consume failed: ${consumeResponse.status} ${await consumeResponse.text()}`);
  }
}
