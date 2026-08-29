// EN: Cloudflare Worker entry point. Started as this project's ONE server-
//     authoritative endpoint that couldn't be moved to client+Firestore
//     (see the main repo's firestore.rules header comment for the full
//     rationale): verifying a real-money Google Play purchase before
//     granting diamonds. Lives on Cloudflare instead of Firebase Cloud
//     Functions because this project has no Blaze billing account (see
//     functions/src/index.ts) — Cloudflare's Workers Free plan doesn't
//     require a payment method on file. See README.md for the one-time
//     setup (Cloudflare account, GCP service account, Play Console
//     linkage, secrets) the project owner has to do before this can
//     verify real purchases. Faz 19 added a second reason a real server has
//     to be involved: the online tournament (see tournament.ts's header) —
//     pairing clubs into a bracket and resolving whole rounds is exactly
//     the kind of cross-club, no-single-client-can-be-trusted computation
//     this Worker already exists for.
// TR: Cloudflare Worker giriş noktası. Bu projenin client+Firestore'a
//     taşınamayan TEK server-authoritative uç noktası olarak başladı (tam
//     gerekçe için ana deponun firestore.rules başlık yorumuna bakın):
//     gerçek parayla elmas vermeden önce bir Google Play satın almasını
//     doğrulamak. Firebase Cloud Functions yerine Cloudflare'de yaşıyor
//     çünkü bu projenin bir Blaze faturalandırma hesabı yok (bkz.
//     functions/src/index.ts) — Cloudflare'in Workers Free planı bir ödeme
//     yöntemi istemiyor. Proje sahibinin bunun gerçek satın almaları
//     doğrulayabilmesi için yapması gereken bir kerelik kurulum
//     (Cloudflare hesabı, GCP servis hesabı, Play Console bağlantısı,
//     secret'lar) için bkz. README.md. Faz 19, gerçek bir sunucunun dahil
//     olması gereken ikinci bir sebep ekledi: online turnuva (bkz.
//     tournament.ts'in başlığı) — kulüpleri bir braket'e eşleştirmek ve
//     tam turları çözmek, bu Worker'ın zaten var olduğu türden, tek bir
//     client'a güvenilemeyecek kulüpler-arası bir hesaplama.
import { verifyFirebaseIdToken, InvalidIdTokenError } from "./firebaseAuth";
import { verifyAndConsumePlayPurchase, InvalidPurchaseError } from "./playDeveloperApi";
import {
  grantDiamondsForPurchase,
  grantPremiumPassUnlock,
  PurchaseAlreadyProcessedError,
} from "./firestoreRest";
import { DIAMOND_PACKS } from "./diamondCatalog";
import { SEASON_PASS_PREMIUM_PRODUCT_ID } from "./seasonPassCatalog";
import {
  advanceTournament,
  registerForTournament,
  NotEligibleForTournamentError,
  RegistrationWindowClosedError,
  TournamentFullError,
} from "./tournament";

export interface Env {
  FIREBASE_PROJECT_ID: string;
  ANDROID_PACKAGE_NAME: string;
  // EN: JSON string of the GCP service account key (set via `wrangler
  // secret put GOOGLE_SERVICE_ACCOUNT_JSON`) — never committed to source.
  // TR: GCP servis hesabı anahtarının JSON string'i (`wrangler secret put
  // GOOGLE_SERVICE_ACCOUNT_JSON` ile ayarlanır) — asla kaynağa commit
  // edilmez.
  GOOGLE_SERVICE_ACCOUNT_JSON: string;
}

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

async function handleValidateIapReceipt(request: Request, env: Env): Promise<Response> {
  const authHeader = request.headers.get("Authorization");
  if (!authHeader?.startsWith("Bearer ")) {
    return jsonResponse({ error: "Missing Authorization header" }, 401);
  }
  const idToken = authHeader.slice("Bearer ".length);

  let clubId: string;
  try {
    clubId = await verifyFirebaseIdToken(idToken, env.FIREBASE_PROJECT_ID);
  } catch (error) {
    if (error instanceof InvalidIdTokenError) {
      return jsonResponse({ error: "Invalid ID token" }, 401);
    }
    throw error;
  }

  const body = (await request.json()) as { productId?: string; purchaseToken?: string };
  const { productId, purchaseToken } = body;
  if (!productId || !purchaseToken) {
    return jsonResponse({ error: "productId and purchaseToken are required" }, 400);
  }

  // EN: Faz 14 — this Worker now recognizes two kinds of product: a
  //     diamonds top-up (consumed each purchase) or the one-time season
  //     pass premium unlock. Which catalog a productId is found in decides
  //     which Firestore write happens after verification — everything
  //     about token verification below is identical either way.
  // TR: Faz 14 — bu Worker artık iki tür ürün tanıyor: bir elmas yüklemesi
  //     (her satın almada tüketilir) ya da bir kerelik pass sistemi premium
  //     açması. Bir productId'nin hangi katalogda bulunduğu, doğrulamadan
  //     sonra hangi Firestore yazmasının olacağına karar verir — aşağıdaki
  //     token doğrulamayla ilgili her şey her iki durumda da aynıdır.
  const diamonds = DIAMOND_PACKS[productId];
  const isSeasonPassPremium = productId === SEASON_PASS_PREMIUM_PRODUCT_ID;
  if (diamonds === undefined && !isSeasonPassPremium) {
    return jsonResponse({ error: "Unknown productId" }, 404);
  }

  const serviceAccount = JSON.parse(env.GOOGLE_SERVICE_ACCOUNT_JSON) as {
    client_email: string;
    private_key: string;
  };

  try {
    await verifyAndConsumePlayPurchase({
      serviceAccount,
      packageName: env.ANDROID_PACKAGE_NAME,
      productId,
      purchaseToken,
    });
  } catch (error) {
    if (error instanceof InvalidPurchaseError) {
      return jsonResponse({ error: "Purchase could not be verified" }, 402);
    }
    throw error;
  }

  const { getGoogleAccessToken } = await import("./googleAuth");
  const firestoreAccessToken = await getGoogleAccessToken(serviceAccount, [
    "https://www.googleapis.com/auth/datastore",
  ]);

  try {
    if (isSeasonPassPremium) {
      await grantPremiumPassUnlock({
        accessToken: firestoreAccessToken,
        projectId: env.FIREBASE_PROJECT_ID,
        clubId,
        purchaseToken,
        productId,
      });
      return jsonResponse({ alreadyProcessed: false, premiumUnlocked: true });
    }

    await grantDiamondsForPurchase({
      accessToken: firestoreAccessToken,
      projectId: env.FIREBASE_PROJECT_ID,
      clubId,
      purchaseToken,
      productId,
      diamonds: diamonds as number,
    });
    return jsonResponse({ alreadyProcessed: false, amountGranted: diamonds });
  } catch (error) {
    if (error instanceof PurchaseAlreadyProcessedError) {
      return jsonResponse({ alreadyProcessed: true });
    }
    throw error;
  }
}

// EN: Faz 19 — the tournament feature's two endpoints. Same Firebase ID
//     token auth pattern as handleValidateIapReceipt above; both share the
//     same "verify token, get a Google access token for the Firestore REST
//     API, delegate to tournament.ts" shape, so they're kept together and
//     local rather than spreading auth-boilerplate across more files. Faz
//     16's handleJoinOnlineQueue (the old FIFO matchmaking queue this
//     replaces) is removed from here — see tournament.ts's header for why
//     — but onlineMatchmaking.ts/onlineMatchEngine.ts are left in place as
//     unreachable dead code rather than deleted, in case anything about the
//     old system needs to be referenced later.
// TR: Faz 19 — turnuva özelliğinin iki uç noktası. Yukarıdaki
//     handleValidateIapReceipt ile aynı Firebase ID token kimlik doğrulama
//     deseni; ikisi de aynı "token'ı doğrula, Firestore REST API için bir
//     Google access token'ı al, tournament.ts'e devret" şeklini paylaşır,
//     bu yüzden auth-boilerplate'i daha fazla dosyaya yaymak yerine birlikte
//     ve yerel tutulur. Bunun yerini alan Faz 16'nın
//     handleJoinOnlineQueue'su (eski FIFO eşleştirme kuyruğu) buradan
//     kaldırıldı — nedeni için tournament.ts'in başlığına bakın — ama
//     onlineMatchmaking.ts/onlineMatchEngine.ts, ileride eski sistemle
//     ilgili bir şeye başvurmak gerekirse diye silinmek yerine erişilemez
//     ölü kod olarak yerinde bırakıldı.
async function authenticatedClubId(request: Request, env: Env): Promise<string | Response> {
  const authHeader = request.headers.get("Authorization");
  if (!authHeader?.startsWith("Bearer ")) {
    return jsonResponse({ error: "Missing Authorization header" }, 401);
  }
  const idToken = authHeader.slice("Bearer ".length);
  try {
    return await verifyFirebaseIdToken(idToken, env.FIREBASE_PROJECT_ID);
  } catch (error) {
    if (error instanceof InvalidIdTokenError) {
      return jsonResponse({ error: "Invalid ID token" }, 401);
    }
    throw error;
  }
}

async function firestoreAccessTokenFor(env: Env): Promise<string> {
  const serviceAccount = JSON.parse(env.GOOGLE_SERVICE_ACCOUNT_JSON) as {
    client_email: string;
    private_key: string;
  };
  const { getGoogleAccessToken } = await import("./googleAuth");
  return getGoogleAccessToken(serviceAccount, ["https://www.googleapis.com/auth/datastore"]);
}

async function handleTournamentRegister(request: Request, env: Env): Promise<Response> {
  const clubIdOrResponse = await authenticatedClubId(request, env);
  if (clubIdOrResponse instanceof Response) return clubIdOrResponse;
  const clubId = clubIdOrResponse;

  const body = (await request.json()) as { clubName?: string; squadAverageRating?: number };
  const { clubName, squadAverageRating } = body;
  if (!clubName || squadAverageRating === undefined) {
    return jsonResponse({ error: "clubName and squadAverageRating are required" }, 400);
  }

  const firestoreAccessToken = await firestoreAccessTokenFor(env);

  try {
    const result = await registerForTournament({
      accessToken: firestoreAccessToken,
      projectId: env.FIREBASE_PROJECT_ID,
      request: { clubId, clubName, squadAverageRating },
    });
    return jsonResponse({ registered: true, seasonId: result.seasonId });
  } catch (error) {
    if (error instanceof RegistrationWindowClosedError) {
      return jsonResponse({ error: "Registration is closed right now" }, 409);
    }
    if (error instanceof NotEligibleForTournamentError) {
      return jsonResponse({ error: "Club is not eligible (Platinum league or above required)" }, 403);
    }
    if (error instanceof TournamentFullError) {
      return jsonResponse({ error: "Tournament bracket is full" }, 409);
    }
    throw error;
  }
}

async function handleTournamentAdvance(request: Request, env: Env): Promise<Response> {
  const clubIdOrResponse = await authenticatedClubId(request, env);
  if (clubIdOrResponse instanceof Response) return clubIdOrResponse;

  const firestoreAccessToken = await firestoreAccessTokenFor(env);
  const result = await advanceTournament({
    accessToken: firestoreAccessToken,
    projectId: env.FIREBASE_PROJECT_ID,
  });
  return jsonResponse({ processedSeasonIds: result.processedSeasonIds });
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);

    if (request.method === "POST" && url.pathname === "/validateIapReceipt") {
      try {
        return await handleValidateIapReceipt(request, env);
      } catch (error) {
        console.error(error);
        return jsonResponse({ error: "Internal error" }, 500);
      }
    }

    if (request.method === "POST" && url.pathname === "/tournament/register") {
      try {
        return await handleTournamentRegister(request, env);
      } catch (error) {
        console.error(error);
        return jsonResponse({ error: "Internal error" }, 500);
      }
    }

    if (request.method === "POST" && url.pathname === "/tournament/advance") {
      try {
        return await handleTournamentAdvance(request, env);
      } catch (error) {
        console.error(error);
        return jsonResponse({ error: "Internal error" }, 500);
      }
    }

    return jsonResponse({ error: "Not found" }, 404);
  },
};
