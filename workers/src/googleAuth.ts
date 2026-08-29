// EN: Server-to-server Google OAuth2 via the JWT Bearer flow (RFC 7523),
//     signed with a GCP service account's private key. This is the piece
//     that lets a Cloudflare Worker act as a trusted backend — the same
//     role Firebase's Admin SDK plays inside a Cloud Function — without
//     needing Cloud Functions itself (project constraint: no Blaze billing
//     account, see functions/src/index.ts's header comment in the main
//     repo). Uses only Web Crypto (available natively in the Workers
//     runtime), no Node.js-only crypto APIs.
// TR: Bir GCP servis hesabının özel anahtarıyla imzalanan, JWT Bearer akışı
//     (RFC 7523) üzerinden sunucudan-sunucuya Google OAuth2. Bu, bir Cloud
//     Function içindeki Firebase Admin SDK'nın oynadığı rolü — Cloud
//     Functions'ın kendisine ihtiyaç duymadan (proje kısıtı: Blaze
//     faturalandırma hesabı yok, ana depodaki functions/src/index.ts'in
//     başlık yorumuna bakın) — bir Cloudflare Worker'ın güvenilir bir
//     backend gibi davranmasını sağlayan parçadır. Sadece Web Crypto
//     kullanır (Workers çalışma zamanında yerel olarak bulunur), Node.js'e
//     özgü kripto API'leri kullanmaz.

interface ServiceAccount {
  client_email: string;
  private_key: string;
}

function base64UrlEncode(data: ArrayBuffer | string): string {
  const bytes = typeof data === "string" ? new TextEncoder().encode(data) : new Uint8Array(data);
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function pemToArrayBuffer(pem: string): ArrayBuffer {
  const base64 = pem
    .replace(/-----BEGIN PRIVATE KEY-----/, "")
    .replace(/-----END PRIVATE KEY-----/, "")
    .replace(/\s/g, "");
  const binary = atob(base64);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes.buffer;
}

async function signJwt(serviceAccount: ServiceAccount, scopes: string[]): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const header = { alg: "RS256", typ: "JWT" };
  const claims = {
    iss: serviceAccount.client_email,
    scope: scopes.join(" "),
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  };

  const unsigned = `${base64UrlEncode(JSON.stringify(header))}.${base64UrlEncode(JSON.stringify(claims))}`;

  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToArrayBuffer(serviceAccount.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"]
  );

  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(unsigned)
  );

  return `${unsigned}.${base64UrlEncode(signature)}`;
}

/// EN: Exchanges a signed JWT for a short-lived Google OAuth2 access
/// token carrying the given scopes (e.g. Firestore + Play Developer API).
/// TR: İmzalanmış bir JWT'yi, verilen kapsamları (örn. Firestore + Play
/// Developer API) taşıyan kısa ömürlü bir Google OAuth2 access token'ıyla
/// değiştirir.
export async function getGoogleAccessToken(
  serviceAccount: ServiceAccount,
  scopes: string[]
): Promise<string> {
  const assertion = await signJwt(serviceAccount, scopes);

  const response = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });

  if (!response.ok) {
    throw new Error(`Google token exchange failed: ${response.status} ${await response.text()}`);
  }

  const data = (await response.json()) as { access_token: string };
  return data.access_token;
}
