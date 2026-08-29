// EN: Verifies a Firebase Auth ID token from scratch, using only Web
//     Crypto — this Worker has no Firebase Admin SDK (that's a Node.js-
//     only package), so it re-implements the small part of what the Admin
//     SDK's `verifyIdToken` does: fetch Google's public JWKS for Firebase
//     tokens, find the key matching the token's `kid`, verify the RS256
//     signature, and check the standard claims (issuer/audience/
//     expiry/subject). This is the only way this Worker learns which club
//     (Firebase uid) is calling it, without trusting a client-supplied uid.
// TR: Bir Firebase Auth ID token'ını sıfırdan, sadece Web Crypto
//     kullanarak doğrular — bu Worker'ın bir Firebase Admin SDK'sı yok (bu
//     sadece Node.js paketi), bu yüzden Admin SDK'nın `verifyIdToken`
//     fonksiyonunun yaptığının küçük bir parçasını yeniden uygular:
//     Firebase token'ları için Google'ın genel JWKS'ini getir, token'ın
//     `kid`'iyle eşleşen anahtarı bul, RS256 imzasını doğrula ve standart
//     iddiaları (issuer/audience/expiry/subject) kontrol et. Bu, bu
//     Worker'ın client'ın verdiği bir uid'e güvenmeden hangi kulübün
//     (Firebase uid) kendisini çağırdığını öğrenmesinin tek yoludur.
const JWKS_URL = "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.google.com";

interface Jwk {
  kid: string;
  n: string;
  e: string;
  kty: string;
  alg: string;
}

function base64UrlDecode(input: string): Uint8Array {
  const padded = input.replace(/-/g, "+").replace(/_/g, "/").padEnd(input.length + ((4 - (input.length % 4)) % 4), "=");
  const binary = atob(padded);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes;
}

let cachedJwks: { keys: Jwk[]; fetchedAt: number } | null = null;

async function fetchJwks(): Promise<Jwk[]> {
  if (cachedJwks && Date.now() - cachedJwks.fetchedAt < 60 * 60 * 1000) {
    return cachedJwks.keys;
  }
  const response = await fetch(JWKS_URL);
  if (!response.ok) throw new Error("Failed to fetch Firebase Auth JWKS");
  const data = (await response.json()) as { keys: Jwk[] };
  cachedJwks = { keys: data.keys, fetchedAt: Date.now() };
  return data.keys;
}

export class InvalidIdTokenError extends Error {}

/// EN: Returns the verified token's `sub` claim (the Firebase uid / this
/// project's clubId) or throws InvalidIdTokenError.
/// TR: Doğrulanmış token'ın `sub` iddiasını (Firebase uid'i / bu projenin
/// clubId'si) döner ya da InvalidIdTokenError fırlatır.
export async function verifyFirebaseIdToken(idToken: string, projectId: string): Promise<string> {
  const parts = idToken.split(".");
  if (parts.length !== 3) throw new InvalidIdTokenError("Malformed token");

  const [headerB64, payloadB64, signatureB64] = parts;
  const header = JSON.parse(new TextDecoder().decode(base64UrlDecode(headerB64))) as { kid?: string; alg?: string };
  const payload = JSON.parse(new TextDecoder().decode(base64UrlDecode(payloadB64))) as {
    iss?: string;
    aud?: string;
    exp?: number;
    sub?: string;
  };

  if (header.alg !== "RS256" || !header.kid) throw new InvalidIdTokenError("Unexpected header");

  const jwks = await fetchJwks();
  const jwk = jwks.find((k) => k.kid === header.kid);
  if (!jwk) throw new InvalidIdTokenError("No matching signing key");

  const key = await crypto.subtle.importKey(
    "jwk",
    { kty: jwk.kty, n: jwk.n, e: jwk.e, alg: "RS256", ext: true },
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["verify"]
  );

  const signedData = new TextEncoder().encode(`${headerB64}.${payloadB64}`);
  const signature = base64UrlDecode(signatureB64);
  const isValid = await crypto.subtle.verify("RSASSA-PKCS1-v1_5", key, signature, signedData);
  if (!isValid) throw new InvalidIdTokenError("Signature verification failed");

  const now = Math.floor(Date.now() / 1000);
  if (!payload.exp || payload.exp < now) throw new InvalidIdTokenError("Token expired");
  if (payload.iss !== `https://securetoken.google.com/${projectId}`) throw new InvalidIdTokenError("Wrong issuer");
  if (payload.aud !== projectId) throw new InvalidIdTokenError("Wrong audience");
  if (!payload.sub) throw new InvalidIdTokenError("Missing subject");

  return payload.sub;
}
