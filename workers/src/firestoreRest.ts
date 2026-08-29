// EN: Minimal Firestore REST API client — every write/read this Worker
//     needs to make, authenticated with a GCP service account's OAuth2
//     access token (see googleAuth.ts) rather than the Admin SDK, since
//     this Worker isn't a Node.js/Cloud Functions environment. Started in
//     Faz 8 (IAP diamonds grant) with a flat string/number/boolean-only
//     value serializer; Faz 16 (online matchmaking) needed nested maps,
//     arrays and timestamps too (a whole MatchResult-shaped document), so
//     [toFirestoreValue] below is now the general recursive version — it
//     stays backward-compatible with every flat value the earlier Faz 8/14
//     functions already send.
// TR: Minimal bir Firestore REST API istemcisi — bu Worker'ın yapması
//     gereken her yazma/okuma, Admin SDK yerine bir GCP servis hesabının
//     OAuth2 access token'ıyla kimlik doğrular (bkz. googleAuth.ts), çünkü
//     bu Worker bir Node.js/Cloud Functions ortamı değil. Faz 8'de (IAP
//     elmas verme) düz string/number/boolean-only bir değer serileştirici
//     ile başladı; Faz 16 (online eşleştirme) iç içe map'lere, dizilere ve
//     timestamp'lere de ihtiyaç duydu (bütün bir MatchResult şeklinde bir
//     doküman), bu yüzden aşağıdaki [toFirestoreValue] artık genel
//     recursive sürüm — daha önceki Faz 8/14 fonksiyonlarının zaten
//     gönderdiği her düz değerle geriye uyumlu kalır.

/// EN: Wrap a number in this to force it to serialize as a Firestore
/// `doubleValue` (e.g. MatchStats.xg) instead of the default
/// integer-truncating behavior plain numbers get.
/// TR: Bir sayıyı, düz sayıların aldığı varsayılan tam sayıya-yuvarlayan
/// davranış yerine bir Firestore `doubleValue` olarak serileştirilmeye
/// zorlamak için bunun içine sarın (örn. MatchStats.xg).
export class FirestoreDouble {
  constructor(public value: number) {}
}

function toFirestoreValue(value: unknown): Record<string, unknown> {
  if (value instanceof FirestoreDouble) return { doubleValue: value.value };
  if (value instanceof Date) return { timestampValue: value.toISOString() };
  if (Array.isArray(value)) {
    return { arrayValue: { values: value.map(toFirestoreValue) } };
  }
  if (typeof value === "string") return { stringValue: value };
  if (typeof value === "number") return { integerValue: String(Math.trunc(value)) };
  if (typeof value === "boolean") return { booleanValue: value };
  if (value !== null && typeof value === "object") {
    return { mapValue: { fields: toFirestoreFields(value as Record<string, unknown>) } };
  }
  throw new Error(`Unsupported Firestore value type: ${typeof value}`);
}

function toFirestoreFields(fields: Record<string, unknown>): Record<string, unknown> {
  const result: Record<string, unknown> = {};
  for (const [key, value] of Object.entries(fields)) {
    result[key] = toFirestoreValue(value);
  }
  return result;
}

/// EN: Reverses toFirestoreValue for the handful of REST value shapes this
/// Worker ever needs to read back (used by the online matchmaking queue
/// scan and the pre-write statsOnline.wins read for the trophy milestone
/// check — see onlineMatchmaking.ts). Not a complete Firestore REST value
/// decoder, just enough for the plain string/integer/double/boolean/map
/// fields this project's documents actually contain.
/// TR: toFirestoreValue'yu, bu Worker'ın okuması gereken birkaç REST değer
/// şekli için tersine çevirir (online eşleştirme kuyruğu taraması ve kupa
/// dönüm noktası kontrolü için yazmadan önceki statsOnline.wins okuması
/// tarafından kullanılır — bkz. onlineMatchmaking.ts). Tam bir Firestore
/// REST değer çözücü değil, sadece bu projenin dokümanlarının gerçekte
/// içerdiği düz string/integer/double/boolean/map alanları için yeterli.
export function fromFirestoreValue(value: Record<string, unknown>): unknown {
  if ("stringValue" in value) return value.stringValue as string;
  if ("integerValue" in value) return Number(value.integerValue);
  if ("doubleValue" in value) return value.doubleValue as number;
  if ("booleanValue" in value) return value.booleanValue as boolean;
  if ("timestampValue" in value) return value.timestampValue as string;
  if ("mapValue" in value) {
    const rawFields = (value.mapValue as { fields?: Record<string, Record<string, unknown>> }).fields ?? {};
    return fromFirestoreFields(rawFields);
  }
  if ("arrayValue" in value) {
    const rawValues = (value.arrayValue as { values?: Record<string, unknown>[] }).values ?? [];
    return rawValues.map((v) => fromFirestoreValue(v));
  }
  return null;
}

export function fromFirestoreFields(
  fields: Record<string, Record<string, unknown>>
): Record<string, unknown> {
  const result: Record<string, unknown> = {};
  for (const [key, value] of Object.entries(fields)) {
    result[key] = fromFirestoreValue(value);
  }
  return result;
}

export class PurchaseAlreadyProcessedError extends Error {}

async function commit({
  accessToken,
  projectId,
  writes,
}: {
  accessToken: string;
  projectId: string;
  writes: unknown[];
}): Promise<void> {
  const response = await fetch(
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents:commit`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${accessToken}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ writes }),
    }
  );

  if (response.status === 400 || response.status === 409) {
    const body = await response.text();
    if (body.includes("already exists")) {
      throw new PurchaseAlreadyProcessedError();
    }
    throw new Error(`Firestore commit failed: ${response.status} ${body}`);
  }

  if (!response.ok) {
    throw new Error(`Firestore commit failed: ${response.status} ${await response.text()}`);
  }
}

/// EN: Writes the purchase audit doc (create-only) and increments
/// wallet/current.diamonds in one atomic commit.
/// TR: Satın alma denetim dokümanını yazar (sadece oluşturma) ve
/// wallet/current.diamonds'ı tek bir atomik commit'te artırır.
export async function grantDiamondsForPurchase({
  accessToken,
  projectId,
  clubId,
  purchaseToken,
  productId,
  diamonds,
}: {
  accessToken: string;
  projectId: string;
  clubId: string;
  purchaseToken: string;
  productId: string;
  diamonds: number;
}): Promise<void> {
  const basePath = `projects/${projectId}/databases/(default)/documents`;
  const purchaseDocPath = `${basePath}/clubs/${clubId}/purchases/${purchaseToken}`;
  const walletDocPath = `${basePath}/clubs/${clubId}/wallet/current`;

  await commit({
    accessToken,
    projectId,
    writes: [
      {
        update: {
          name: purchaseDocPath,
          fields: toFirestoreFields({
            type: "iap_diamonds",
            productId,
            purchaseToken,
            amountGranted: diamonds,
          }),
        },
        currentDocument: { exists: false },
      },
      {
        transform: {
          document: walletDocPath,
          fieldTransforms: [
            {
              fieldPath: "diamonds",
              increment: { integerValue: String(diamonds) },
            },
          ],
        },
      },
    ],
  });
}

/// EN: Writes the purchase audit doc (create-only, same idempotency
/// guarantee as grantDiamondsForPurchase) and sets
/// seasonPass/current.premiumUnlocked to true in one atomic commit (Faz
/// 14). Uses an `update` write with an explicit `updateMask` — rather than
/// a `transform` like the diamonds increment above — because this is a
/// plain field set, not a numeric increment; the mask is what keeps this
/// write from clobbering the rest of the season pass document (xp,
/// claimedFreeTiers, etc.) with an otherwise-empty payload, and the Firestore
/// REST API creates the document if it doesn't exist yet either way, so this
/// works whether or not the client has ever written a seasonPass/current
/// doc of its own.
/// TR: Satın alma denetim dokümanını yazar (sadece oluşturma,
/// grantDiamondsForPurchase ile aynı idempotency garantisi) ve tek bir
/// atomik commit'te seasonPass/current.premiumUnlocked'ı true yapar (Faz
/// 14). Yukarıdaki diamonds artışı gibi bir `transform` yerine açık bir
/// `updateMask` ile bir `update` yazması kullanır — çünkü bu sayısal bir
/// artış değil, düz bir alan ataması; mask, bu yazmanın pass sisteminin
/// geri kalanını (xp, claimedFreeTiers vb.) aksi halde boş bir yükle
/// ezmesini engelleyen şeydir, ve Firestore REST API dokümanı henüz
/// mevcut olmasa bile her halükarda oluşturur, bu yüzden client'ın kendi
/// seasonPass/current dokümanını hiç yazmamış olsa da çalışır.
export async function grantPremiumPassUnlock({
  accessToken,
  projectId,
  clubId,
  purchaseToken,
  productId,
}: {
  accessToken: string;
  projectId: string;
  clubId: string;
  purchaseToken: string;
  productId: string;
}): Promise<void> {
  const basePath = `projects/${projectId}/databases/(default)/documents`;
  const purchaseDocPath = `${basePath}/clubs/${clubId}/purchases/${purchaseToken}`;
  const seasonPassDocPath = `${basePath}/clubs/${clubId}/seasonPass/current`;

  await commit({
    accessToken,
    projectId,
    writes: [
      {
        update: {
          name: purchaseDocPath,
          fields: toFirestoreFields({
            type: "iap_season_pass_premium",
            productId,
            purchaseToken,
          }),
        },
        currentDocument: { exists: false },
      },
      {
        update: {
          name: seasonPassDocPath,
          fields: toFirestoreFields({ premiumUnlocked: true }),
        },
        updateMask: { fieldPaths: ["premiumUnlocked"] },
      },
    ],
  });
}

export interface QueueEntry {
  clubId: string;
  clubName: string;
  squadAverageRating: number;
  leagueTypeCode: string;
}

/// EN: Faz 16 — scans the top-level onlineMatchmakingQueue collection
/// (oldest-first) for a waiting opponent. Returns up to [limit] entries so
/// the caller can skip its own queue doc (from a previous abandoned
/// attempt) without a second round trip; a plain `runQuery` rather than a
/// filtered one to keep the structured-query payload simple — a queue is
/// expected to be small (single-digit waiting players at most in this
/// project's scale), so client-side filtering of a handful of rows costs
/// nothing.
/// TR: Faz 16 — bekleyen bir rakip için üst seviye onlineMatchmakingQueue
/// koleksiyonunu (en eskiden başlayarak) tarar. Çağıranın (önceki
/// yarıda bırakılmış bir denemeden kalan) kendi kuyruk dokümanını ikinci
/// bir gidiş-dönüş olmadan atlayabilmesi için [limit]'e kadar girdi döner;
/// yapılandırılmış sorgu yükünü basit tutmak için filtreli değil düz bir
/// `runQuery` — bir kuyruğun küçük olması beklenir (bu projenin
/// ölçeğinde en fazla tek haneli bekleyen oyuncu), bu yüzden birkaç
/// satırın client tarafında filtrelenmesinin hiçbir maliyeti yok.
export async function queryOldestQueueEntries({
  accessToken,
  projectId,
  limit,
}: {
  accessToken: string;
  projectId: string;
  limit: number;
}): Promise<QueueEntry[]> {
  const response = await fetch(
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents:runQuery`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${accessToken}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        structuredQuery: {
          from: [{ collectionId: "onlineMatchmakingQueue" }],
          orderBy: [{ field: { fieldPath: "queuedAt" }, direction: "ASCENDING" }],
          limit,
        },
      }),
    }
  );

  if (!response.ok) {
    throw new Error(`Firestore runQuery failed: ${response.status} ${await response.text()}`);
  }

  const rows = (await response.json()) as {
    document?: { name: string; fields: Record<string, Record<string, unknown>> };
  }[];

  return rows
    .filter((row) => row.document)
    .map((row) => {
      const doc = row.document!;
      const clubId = doc.name.split("/").pop()!;
      const fields = fromFirestoreFields(doc.fields);
      return {
        clubId,
        clubName: fields.clubName as string,
        squadAverageRating: fields.squadAverageRating as number,
        leagueTypeCode: fields.leagueTypeCode as string,
      };
    });
}

/// EN: Faz 16 — reads a single document's fields (used to check the
/// winning club's current statsOnline.wins before deciding whether this
/// win crosses the online-tournament-trophy milestone). Returns null if
/// the document doesn't exist yet (a club's first-ever online match).
/// TR: Faz 16 — tek bir dokümanın alanlarını okur (kazanan kulübün mevcut
/// statsOnline.wins'ini, bu galibiyetin online-turnuva-kupası dönüm
/// noktasını geçip geçmediğine karar vermeden önce kontrol etmek için
/// kullanılır). Doküman henüz yoksa (bir kulübün ilk online maçı) null
/// döner.
export async function getDocumentFields({
  accessToken,
  projectId,
  path,
}: {
  accessToken: string;
  projectId: string;
  path: string;
}): Promise<Record<string, unknown> | null> {
  const response = await fetch(
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/${path}`,
    { headers: { Authorization: `Bearer ${accessToken}` } }
  );

  if (response.status === 404) return null;
  if (!response.ok) {
    throw new Error(`Firestore get failed: ${response.status} ${await response.text()}`);
  }

  const doc = (await response.json()) as { fields?: Record<string, Record<string, unknown>> };
  return fromFirestoreFields(doc.fields ?? {});
}

/// EN: Faz 16 — the general-purpose commit used by onlineMatchmaking.ts,
/// exposed directly (rather than another single-purpose wrapper like the
/// two functions above) since matchmaking's write shape genuinely varies
/// by outcome (queued vs. matched, and matched writes 2-8 documents
/// depending on the trophy milestone check).
/// TR: Faz 16 — onlineMatchmaking.ts tarafından kullanılan genel amaçlı
/// commit, doğrudan dışa açılır (yukarıdaki iki fonksiyon gibi başka bir
/// tek-amaçlı sarmalayıcı yerine) çünkü eşleştirmenin yazma şekli sonuca
/// göre gerçekten değişir (sıraya girme vs. eşleşme, ve eşleşme kupa
/// dönüm noktası kontrolüne bağlı olarak 2-8 doküman yazar).
export { commit, toFirestoreValue, toFirestoreFields };

export interface FirestoreQueryDoc {
  id: string;
  fields: Record<string, unknown>;
  updateTime: string;
}

/// EN: Faz 19 — the tournament feature's general-purpose collection query,
/// generalizing queryOldestQueueEntries above to any collection, any
/// (optional) top-level parent document, and an optional single equality
/// filter. Used for: reading every registration under one
/// tournamentSeasons/{seasonId} (parentPath set), reading every match of a
/// given round under the same season (parentPath + filter), and scanning
/// the top-level tournamentSeasons collection for seasons in a given status
/// (no parentPath). Like queryOldestQueueEntries, this issues one plain
/// `runQuery` with no pagination — acceptable because a tournament's
/// realistic registrant/match counts per query are small relative to
/// Firestore's response limits (see tournament.ts's header for the explicit
/// scale ceiling this assumption relies on).
/// TR: Faz 19 — turnuva özelliğinin genel amaçlı koleksiyon sorgusu,
/// yukarıdaki queryOldestQueueEntries'i herhangi bir koleksiyona, isteğe
/// bağlı bir üst seviye ebeveyn dokümana ve isteğe bağlı tek bir eşitlik
/// filtresine genelleştirir. Kullanım yerleri: bir
/// tournamentSeasons/{seasonId} altındaki her kaydı okumak (parentPath
/// ayarlı), aynı sezonun altında belirli bir turun her maçını okumak
/// (parentPath + filter), ve üst seviye tournamentSeasons koleksiyonunu
/// belirli bir durumdaki sezonlar için taramak (parentPath yok).
/// queryOldestQueueEntries gibi, sayfalama olmadan düz bir tek `runQuery`
/// gönderir — bir turnuvanın gerçekçi kayıt/maç sayıları sorgu başına
/// Firestore'un yanıt limitlerine göre küçük olduğu için kabul edilebilir
/// (bu varsayımın dayandığı açık ölçek tavanı için tournament.ts'in
/// başlığına bakın).
export async function runCollectionQuery({
  accessToken,
  projectId,
  parentPath,
  collectionId,
  where,
}: {
  accessToken: string;
  projectId: string;
  /// EN: Path relative to the documents root, e.g. "tournamentSeasons/abc"
  /// — omit to query a top-level collection.
  /// TR: Documents kökünden göreli bir yol, örn. "tournamentSeasons/abc" —
  /// üst seviye bir koleksiyonu sorgulamak için atlayın.
  parentPath?: string;
  collectionId: string;
  where?: { fieldPath: string; op: string; value: unknown };
}): Promise<FirestoreQueryDoc[]> {
  const basePath = `projects/${projectId}/databases/(default)/documents`;
  const url = parentPath
    ? `https://firestore.googleapis.com/v1/${basePath}/${parentPath}:runQuery`
    : `https://firestore.googleapis.com/v1/${basePath}:runQuery`;

  const structuredQuery: Record<string, unknown> = {
    from: [{ collectionId }],
  };
  if (where) {
    structuredQuery.where = {
      fieldFilter: {
        field: { fieldPath: where.fieldPath },
        op: where.op,
        value: toFirestoreValue(where.value),
      },
    };
  }

  const response = await fetch(url, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${accessToken}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({ structuredQuery }),
  });

  if (!response.ok) {
    throw new Error(`Firestore runQuery failed: ${response.status} ${await response.text()}`);
  }

  const rows = (await response.json()) as {
    document?: { name: string; fields?: Record<string, Record<string, unknown>>; updateTime: string };
  }[];

  return rows
    .filter((row) => row.document)
    .map((row) => {
      const doc = row.document!;
      return {
        id: doc.name.split("/").pop()!,
        fields: fromFirestoreFields(doc.fields ?? {}),
        updateTime: doc.updateTime,
      };
    });
}

/// EN: Faz 19 — like getDocumentFields, but also returns the document's
/// `updateTime` so a caller can use it as an optimistic-concurrency
/// precondition (`currentDocument: { updateTime }`) on a later commit — see
/// tournament.ts's advanceTournament, which uses this to make sure two
/// overlapping opportunistic /tournament/advance calls can't both "win" the
/// same phase transition (whichever commits first moves updateTime forward;
/// the second's precondition then fails and it no-ops instead of double-
/// simulating a round).
/// TR: Faz 19 — getDocumentFields gibi, ama ayrıca çağıranın onu iyimser-
/// eşzamanlılık ön koşulu (`currentDocument: { updateTime }`) olarak
/// sonraki bir commit'te kullanabilmesi için dokümanın `updateTime`'ını da
/// döner — bkz. tournament.ts'in advanceTournament'ı, bunu iki çakışan
/// fırsatçı /tournament/advance çağrısının aynı faz geçişini ikisinin de
/// "kazanamamasını" sağlamak için kullanır (hangisi önce commit ederse
/// updateTime'ı ileri taşır; ikincisinin ön koşulu sonra başarısız olur ve
/// bir turu iki kez simüle etmek yerine no-op yapar).
export async function getDocumentWithMeta({
  accessToken,
  projectId,
  path,
}: {
  accessToken: string;
  projectId: string;
  path: string;
}): Promise<{ fields: Record<string, unknown>; updateTime: string } | null> {
  const response = await fetch(
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/${path}`,
    { headers: { Authorization: `Bearer ${accessToken}` } }
  );

  if (response.status === 404) return null;
  if (!response.ok) {
    throw new Error(`Firestore get failed: ${response.status} ${await response.text()}`);
  }

  const doc = (await response.json()) as { fields?: Record<string, Record<string, unknown>>; updateTime: string };
  return { fields: fromFirestoreFields(doc.fields ?? {}), updateTime: doc.updateTime };
}
