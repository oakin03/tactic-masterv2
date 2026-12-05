// EN: Faz 19 — the real online mode: a single-elimination TOURNAMENT,
//     replacing Faz 16's FIFO 1-shot matchmaking queue (see
//     onlineMatchmaking.ts's header, left in place as dead code — its route
//     is removed from index.ts so it's no longer reachable). Project owner
//     spec (verbatim, Turkish): only clubs that reached the Platinum league
//     may enter; registration opens every Sunday and closes 2 hours before
//     the tournament's first match; the first match is every Monday 08:00,
//     the second (next round) the same day at 20:00, continuing at that
//     08:00/20:00 daily cadence — 2 rounds resolved per day — until one
//     champion remains; single elimination, one match per pairing, winners
//     advance; up to 16384 clubs (2^14) may be in the bracket; missing real
//     slots are filled with bots rated close to whichever real opponent
//     they're paired against; winner and runner-up receive rewards.
//
//     NO SERVER CRON: this project deliberately avoids a Cloudflare Cron
//     Trigger (infra that needs its own `wrangler deploy` a human must run
//     and verify — see this repo's top-level brief). Instead this module is
//     driven by the client-triggered "opportunistic advancement" pattern
//     already used for this project's other real-time timers (see
//     lib/features/facility/data/facility_repository.dart's
//     resolveDueUpgrades): POST /tournament/advance checks the current
//     wall-clock time against the stored schedule and performs whichever
//     phase transition (if any) is due, then no-ops. Every open of the
//     tournament screen calls it, so real users passively drive the
//     schedule forward. This is eventually-correct, not instantaneous: a
//     phase transition only actually happens once SOME signed-in club opens
//     the tournament screen after it's due.
//
//     SCALE DESIGN this whole module relies on: the bracket is sized to the
//     ACTUAL registrant count (see [nextPowerOfTwo]), not always inflated to
//     the full 16384 cap — no wasted bot-filled slots for a small week. A
//     phase transition's writes (round-1 match creation, a round's results +
//     next round's pairings) are NOT limited to Firestore's 500-writes-per-
//     commit cap: [commitInChunks] splits them into [MAX_WRITES_PER_TRANSITION]
//     -sized commits, sequentially, so this module supports the project
//     owner's full 16384-club spec (an earlier version of this file instead
//     capped registration down to what ONE commit could hold — ~512 clubs —
//     which silently stalled every tournament past that size; rejected once
//     that consequence was actually explained, correctly). Each chunk is an
//     independent, idempotent, deterministic-path `update` (see
//     [commitInChunks]'s own header for the full retry-safety argument); the
//     ACTUAL state transition (season status/currentRound, and — exactly
//     once, never chunked — reward grants) is gated behind one final small
//     `currentDocument.updateTime`-guarded commit that only runs after every
//     chunk has succeeded. See [tryCloseRegistrationAndGenerateBracket] and
//     [tryResolveDueRounds] for where this split actually happens.
//     The remaining scale ceiling this module does NOT yet handle: reading
//     a round's matches (or a season's registrations) is one un-paginated
//     `runQuery` (see [runCollectionQuery] in firestoreRest.ts) — fine deep
//     into the thousands of documents, but if this project ever needs a
//     bracket so large a single query response becomes the bottleneck,
//     that's the next thing to revisit (cursor-paginated queries), flagged
//     here rather than silently mishandled.
//
//     TESTING NOTE: this project has no JS/TS test runner wired up yet (see
//     online_match_repository_test.dart's header for that established
//     precedent) — this file's pure functions are verified by `tsc
//     --noEmit` and manual review, same as every other Worker function.
//     Because the bracket-sizing/seeding math here is exactly the kind of
//     thing that's easy to get subtly wrong (off-by-one round counts, odd
//     registrant counts, seed-parity bugs), an INDEPENDENT mirror of it
//     (not shared code — see this project's Dart/TS boundary convention)
//     lives in lib/features/tournament/domain/tournament_math.dart and IS
//     covered by real `flutter test` unit tests, since that's this
//     project's only wired-up test runner. The two implementations must be
//     kept in sync by hand if this algorithm ever changes; see that Dart
//     file's header for the same note from the other side.
// TR: Faz 19 — gerçek online mod: Faz 16'nın FIFO tek seferlik eşleştirme
//     kuyruğunun yerini alan bir TEK ELEMELİ TURNUVA (bkz.
//     onlineMatchmaking.ts'in başlığı, ölü kod olarak yerinde bırakıldı —
//     rotası index.ts'ten kaldırıldığı için artık erişilebilir değil).
//     Proje sahibi talimatı (birebir, Türkçe): sadece Platin ligine ulaşmış
//     kulüpler katılabilir; kayıtlar her pazar açılır ve turnuvanın ilk
//     maçından 2 saat önce kapanır; ilk maç her pazartesi 08:00'de, ikincisi
//     (sonraki tur) aynı gün 20:00'de, bu 08:00/20:00 günlük ritmiyle devam
//     eder — günde 2 tur çözülür — bir şampiyon kalana kadar; tek eleme, eşleşme
//     başına tek maç, kazananlar tur atlar; braket'te en fazla 16384 kulüp
//     (2^14) olabilir; eksik gerçek slotlar, eşleştirildikleri gerçek rakibe
//     yakın derecelendirilmiş botlarla doldurulur; kazanan ve ikinci ödül
//     alır.
//
//     SUNUCU CRON'U YOK: bu proje bilerek bir Cloudflare Cron Trigger'dan
//     kaçınıyor (bir insanın çalıştırıp doğrulaması gereken kendi
//     `wrangler deploy`'una ihtiyaç duyan altyapı — bkz. bu deponun üst
//     seviye brief'i). Bunun yerine bu modül, bu projenin diğer gerçek
//     zamanlı sayaçları için zaten kullanılan "fırsatçı ilerletme" deseniyle
//     yönlendirilir (bkz. lib/features/facility/data/
//     facility_repository.dart'ın resolveDueUpgrades'i): POST
//     /tournament/advance, mevcut gerçek zamanı saklı programa karşı
//     kontrol eder ve (varsa) hangi faz geçişi gerekiyorsa onu yapar, sonra
//     no-op olur. Turnuva ekranının her açılışı bunu çağırır, böylece gerçek
//     kullanıcılar programı pasif olarak ileri sürer. Bu eventually-correct'tir,
//     anlık değil: bir faz geçişi sadece BİRİ turnuva ekranını gerekli zaman
//     geçtikten SONRA açtığında gerçekten olur.
//
//     Bu modülün tamamının dayandığı ÖLÇEK TASARIMI: braket, her zaman
//     16384 tavanına şişirilmek yerine GERÇEK kayıt sayısına göre
//     boyutlandırılır (bkz. [nextPowerOfTwo]) — küçük bir hafta için boşa
//     harcanan botla-doldurulmuş slot yok. Bir faz geçişinin yazmaları
//     (1. tur maç oluşturma, bir turun sonuçları + sonraki turun
//     eşleştirmeleri) Firestore'un commit başına 500-yazma tavanıyla
//     SINIRLI DEĞİLDİR: [commitInChunks] bunları sıralı olarak
//     [MAX_WRITES_PER_TRANSITION] boyutlu commit'lere böler, böylece bu
//     modül proje sahibinin tam 16384-kulüp talimatını destekler (bu
//     dosyanın önceki bir sürümü bunun yerine kaydı TEK bir commit'in
//     kaldırabileceği kadara — ~512 kulüp — sabitliyordu, ki bu o boyutu
//     geçen her turnuvayı sessizce tıkıyordu — bu sonuç gerçekten
//     açıklandığında haklı olarak reddedildi). Her chunk bağımsız,
//     idempotent, deterministik-yollu bir `update`'tir (tam tekrar-deneme-
//     güvenliği argümanı için [commitInChunks]'ın kendi başlığına bakın);
//     ASIL durum geçişi (sezon durumu/currentRound, ve — tam olarak bir
//     kez, asla chunk'lanmadan — ödül verme) her chunk başarılı olduktan
//     sonra çalışan tek, küçük bir `currentDocument.updateTime`-korumalı
//     commit'in arkasına kilitlenir. Bu ayrımın gerçekte nerede olduğu için
//     [tryCloseRegistrationAndGenerateBracket] ve [tryResolveDueRounds]'a
//     bakın.
//     Bu modülün henüz ele almadığı kalan ölçek tavanı: bir turun
//     maçlarını (ya da bir sezonun kayıtlarını) okumak sayfalanmamış tek
//     bir `runQuery`dir (bkz. firestoreRest.ts'teki [runCollectionQuery]) —
//     binlerce dokümana kadar sorun değil, ama bu proje bir gün tek bir
//     sorgu yanıtının darboğaz haline geleceği kadar büyük bir braket'e
//     ihtiyaç duyarsa, sırada gözden geçirilmesi gereken şey budur (cursor
//     sayfalamalı sorgular), sessizce yanlış ele alınmak yerine burada
//     bayraklandı.
//
//     TEST NOTU: bu projede henüz kurulmuş bir JS/TS test çalıştırıcısı yok
//     (bkz. online_match_repository_test.dart'ın başlığındaki yerleşik
//     emsal) — bu dosyanın saf fonksiyonları `tsc --noEmit` ve elle inceleme
//     ile doğrulanır, Worker'ın her diğer fonksiyonuyla aynı. Buradaki
//     braket-boyutlandırma/seeding matematiği tam olarak yanlış anlaşılması
//     kolay türden şeyler olduğundan (off-by-one tur sayıları, tek sayı
//     kayıt sayıları, seed-parite hataları), bunun BAĞIMSIZ bir aynası
//     (paylaşılan kod değil — bu projenin Dart/TS sınırı geleneğine bakın)
//     lib/features/tournament/domain/tournament_math.dart'ta yaşar ve
//     gerçek `flutter test` birim testleriyle KAPSANIR, çünkü bu projenin
//     tek kurulu test çalıştırıcısı bu. Bu algoritma bir gün değişirse iki
//     uygulama elle senkronize tutulmalı; diğer taraftan aynı not için o
//     Dart dosyasının başlığına bakın.
import {
  commit,
  getDocumentFields,
  getDocumentWithMeta,
  runCollectionQuery,
  toFirestoreFields,
  PurchaseAlreadyProcessedError,
} from "./firestoreRest";
import { simulateOnlineMatch } from "./onlineMatchEngine";

export const REGISTRATION_CLOSE_BUFFER_MS = 2 * 60 * 60 * 1000;

/// EN: Turkey is a fixed UTC+3 offset with no DST since 2016 — a plain
/// constant offset is correct and much simpler than a real timezone
/// database, which isn't available in the Workers runtime anyway.
/// TR: Türkiye 2016'dan beri DST'siz sabit bir UTC+3 ofseti — düz bir sabit
/// ofset doğrudur ve zaten Workers runtime'ında mevcut olmayan gerçek bir
/// zaman dilimi veritabanından çok daha basittir.
export const TOURNAMENT_TZ_OFFSET_MS = 3 * 60 * 60 * 1000;

/// EN: See this file's header — the scale ceiling a single atomic
/// phase-transition commit is kept under (Firestore's own limit is 500).
/// TR: Bu dosyanın başlığına bakın — tek bir atomik faz-geçişi commit'inin
/// altında tutulduğu ölçek tavanı (Firestore'un kendi limiti 500'dür).
export const MAX_WRITES_PER_TRANSITION = 480;

/// EN: Hard cap from the project owner's spec (2^14). Safe to enforce
/// literally now that bracket generation and round resolution both write in
/// [MAX_WRITES_PER_TRANSITION]-sized chunks (see [commitInChunks] and this
/// file's header) instead of one all-at-once commit — an earlier version of
/// this constant derived a much smaller effective cap (~512) from
/// [MAX_WRITES_PER_TRANSITION] to avoid silently stalling a large
/// tournament, which is no longer a risk now that bracket size isn't tied
/// to single-commit capacity at all.
/// TR: Proje sahibinin talimatından sabit tavan (2^14). Braket üretimi ve
/// tur çözme artık ikisi de tek seferlik bir commit yerine
/// [MAX_WRITES_PER_TRANSITION] boyutlu chunk'larla yazdığından (bkz.
/// [commitInChunks] ve bu dosyanın başlığı) artık literal olarak
/// uygulanması güvenli — bu sabitin önceki bir sürümü, büyük bir turnuvayı
/// sessizce tıkamamak için [MAX_WRITES_PER_TRANSITION]'dan çok daha küçük
/// etkin bir tavan (~512) türetiyordu, ki braket boyutu artık tek-commit
/// kapasitesine hiç bağlı olmadığından bu bir risk değil.
export const MAX_BRACKET_SIZE = 16384;

/// EN: the developer's placeholder reward amounts per the project plan — tune
/// after playtesting, same status as every other numeric constant in this
/// codebase. The winner's reward is deliberately much bigger than the
/// runner-up's. The "guaranteed player pack" half of the reward is rolled
/// CLIENT-SIDE instead (see lib/features/tournament/domain/
/// tournament_rewards.dart) so it can reuse the exact same
/// generateAttributes/generateRandomName helpers every other player-roll
/// in this codebase uses, rather than re-inventing player generation in
/// TypeScript — only the currency half, which Firestore's rules forbid a
/// client from ever granting itself (diamonds) or which should be
/// server-authoritative for a competitive reward (softCurrency here), is
/// granted from this Worker.
/// TR: Proje planına göre geliştiricinin yer tutucu ödül miktarları — playtest
/// sonrası ince ayar yapılacak, bu koddaki her diğer sayısal sabitle aynı
/// statü. Kazananın ödülü bilerek ikincinin ödülünden çok daha büyük.
/// Ödülün "garanti oyuncu paketi" yarısı bunun yerine CLIENT-SIDE zar atılır
/// (bkz. lib/features/tournament/domain/tournament_rewards.dart) böylece bu
/// koddaki her diğer oyuncu zarının kullandığı tam olarak aynı
/// generateAttributes/generateRandomName yardımcılarını yeniden
/// kullanabilir, TypeScript'te oyuncu üretimini yeniden icat etmek yerine —
/// sadece Firestore kurallarının bir client'ın kendine asla veremeyeceği
/// (diamonds) ya da rekabetçi bir ödül için server-authoritative olması
/// gereken (buradaki softCurrency) para birimi yarısı bu Worker'dan verilir.
export const TOURNAMENT_WINNER_REWARD = { diamonds: 200, softCurrency: 1000 };
export const TOURNAMENT_RUNNER_UP_REWARD = { diamonds: 100, softCurrency: 500 };

/// EN: Isolated, obviously-named eligibility check (project owner spec:
/// only Platinum-or-above clubs may enter) so raising the bar later, if a
/// 5th league type above Platinum is ever added, is a one-line change here
/// — mirrors lib/features/tournament/domain/tournament_eligibility.dart's
/// identically-scoped Dart check.
/// TR: İzole, açıkça adlandırılmış uygunluk kontrolü (proje sahibi
/// talimatı: sadece Platin-ve-üstü kulüpler katılabilir) böylece ileride
/// Platin'in üstünde bir 5. lig tipi eklenirse çıtayı yükseltmek burada
/// tek satırlık bir değişiklik olur — lib/features/tournament/domain/
/// tournament_eligibility.dart'ın aynı kapsamlı Dart kontrolünü yansıtır.
export function isEligibleLeagueTypeCode(code: string | undefined): boolean {
  return code === "platinum";
}

// ---------------------------------------------------------------------
// Pure bracket-sizing / seeding math (see this file's header for why an
// independent, tested mirror of this section lives in the Dart client).
// ---------------------------------------------------------------------

/// EN: Smallest power of two that fits [n] real registrants, minimum 2 (a
/// single registrant still needs one bot opponent to form a match) and
/// capped at [cap]. See this file's header for why the bracket is sized to
/// the actual registrant count rather than always inflated to the cap.
/// TR: [n] gerçek kaydı sığdıran en küçük 2'nin kuvveti, minimum 2 (tek bir
/// kayıt bile bir maç oluşturmak için bir bot rakibe ihtiyaç duyar) ve
/// [cap] ile sınırlı. Braket'in neden her zaman tavana şişirilmek yerine
/// gerçek kayıt sayısına göre boyutlandırıldığı için bu dosyanın başlığına
/// bakın.
export function nextPowerOfTwo(n: number, cap: number = MAX_BRACKET_SIZE): number {
  if (n <= 1) return 2;
  let p = 2;
  while (p < n) p *= 2;
  return Math.min(p, cap);
}

/// EN: log2(bracketSize) via integer halving rather than Math.log2, to
/// avoid any floating-point edge case on the exact powers of two this is
/// always called with.
/// TR: Her zaman kendisiyle çağrıldığı tam 2'nin kuvvetlerinde herhangi bir
/// floating-point kenar durumundan kaçınmak için Math.log2 yerine tam sayı
/// yarılama ile log2(bracketSize).
export function totalRounds(bracketSize: number): number {
  let rounds = 0;
  let size = bracketSize;
  while (size > 1) {
    size = Math.floor(size / 2);
    rounds++;
  }
  return rounds;
}

/// EN: The standard single-elimination seeding order: for a bracket of
/// [size] slots, returns a [size]-length array of 1-indexed seed numbers in
/// bracket-slot order, such that adjacent pairs (order[0] vs order[1],
/// order[2] vs order[3], ...) are round-1 matchups and the strongest seeds
/// meet the weakest ones first (seed 1 vs seed [size], seed 2 vs seed
/// [size]-1, etc. — a well-known recursive construction: start with [1],
/// and to double the bracket from m to 2m, replace every seed s with the
/// pair (s, 2m+1-s)). Combined with assigning the weakest seed numbers to
/// bot slots (see [tryCloseRegistrationAndGenerateBracket]), this both
/// gives real clubs a fair seeded draw AND guarantees no round-1 match is
/// bot-vs-bot whenever there are real registrants to pair them against (see
/// this function's unit tests in tournament_math_test.dart on the Dart
/// side for the proof sketch: bot count is always < size/2 whenever any
/// bots exist, and round-1 partners are always (s, size+1-s), so a bot seed
/// s > registrantCount can only be paired with size+1-s <= size/2 <
/// registrantCount, i.e. a real seed).
/// TR: Standart tek-eleme seeding sırası: [size] slotluk bir braket için,
/// bitişik çiftlerin (order[0] vs order[1], order[2] vs order[3], ...) 1.
/// tur eşleşmeleri olduğu ve en güçlü seed'lerin en zayıflarla önce
/// karşılaştığı (seed 1 vs seed [size], seed 2 vs seed [size]-1, vb. — iyi
/// bilinen bir recursive inşa: [1] ile başla, ve braket'i m'den 2m'ye
/// katlamak için her seed s'yi (s, 2m+1-s) çiftiyle değiştir) [size]
/// uzunluğunda, braket-slotu sırasında 1-indeksli seed numaraları dizisi
/// döner. En zayıf seed numaralarını bot slotlarına atamakla birleştiğinde
/// (bkz. [tryCloseRegistrationAndGenerateBracket]), bu hem gerçek
/// kulüplere adil bir seeded çekiliş verir HEM DE eşleştirilecek gerçek
/// kayıtlar olduğu sürece hiçbir 1. tur maçının bot-vs-bot olmamasını
/// garanti eder (kanıt taslağı için Dart tarafındaki
/// tournament_math_test.dart'taki bu fonksiyonun birim testlerine bakın:
/// herhangi bir bot varsa bot sayısı her zaman size/2'den küçüktür, ve 1.
/// tur ortakları her zaman (s, size+1-s)'dir, bu yüzden bir bot seed'i
/// s > registrantCount sadece size+1-s <= size/2 < registrantCount ile,
/// yani gerçek bir seed ile eşleştirilebilir).
export function standardSeedOrder(size: number): number[] {
  let seeds = [1];
  while (seeds.length < size) {
    const m = seeds.length * 2;
    const next: number[] = [];
    for (const s of seeds) {
      next.push(s);
      next.push(m + 1 - s);
    }
    seeds = next;
  }
  return seeds;
}

/// EN: Scatters a bot's rating around [targetRating] by up to ±5, clamped
/// to the same 30-99 band every generated player/opponent in this codebase
/// uses — mirrors the reasoning in lib/features/match/domain/
/// match_engine.dart's generateOpponentSquad ("scatter around a target
/// average rating"), just applied to a single club-level number instead of
/// 11 individual players.
/// TR: Bir botun derecesini [targetRating] etrafında ±5'e kadar dağıtır, bu
/// koddaki üretilen her oyuncunun/rakibin kullandığı aynı 30-99 bandına
/// sınırlanır — lib/features/match/domain/match_engine.dart'ın
/// generateOpponentSquad'ındaki gerekçeyi yansıtır ("bir hedef ortalama
/// derece etrafında dağıt"), sadece 11 ayrı oyuncu yerine tek bir kulüp
/// seviyesi sayıya uygulanır.
function scatterBotRating(targetRating: number, random: () => number): number {
  const delta = Math.floor(random() * 11) - 5; // -5..+5 inclusive
  return Math.min(99, Math.max(30, Math.round(targetRating + delta)));
}

const BOT_CLUB_NAMES = [
  "Gölge FC",
  "Robot United",
  "Sentetik Spor",
  "Otomat Gücü",
  "Dijital Yıldızlar",
  "Sanal Kartal",
  "Kod Kulübü",
  "Yapay Şahin",
  "Devre Dışı SK",
  "Piksel Spor",
];

function randomBotName(seed: number): string {
  return `${BOT_CLUB_NAMES[seed % BOT_CLUB_NAMES.length]} #${seed}`;
}

// ---------------------------------------------------------------------
// Pure Sunday-registration / Monday-08:00-and-20:00 schedule math.
// ---------------------------------------------------------------------

function trWallClock(instant: Date): Date {
  return new Date(instant.getTime() + TOURNAMENT_TZ_OFFSET_MS);
}

function fromTrWallClock(wallClock: Date): Date {
  return new Date(wallClock.getTime() - TOURNAMENT_TZ_OFFSET_MS);
}

/// EN: The most recent Sunday 00:00 Turkey-time at or before [now],
/// returned as the actual UTC instant it corresponds to. This is the
/// registration-window anchor for the cycle [now] falls in — see
/// [registrationWindow].
/// TR: [now]'da ya da öncesinde, Türkiye saatiyle en son Pazar 00:00,
/// karşılık geldiği gerçek UTC anı olarak döner. Bu, [now]'un içine
/// düştüğü döngü için kayıt-penceresi çapasıdır — bkz. [registrationWindow].
export function currentCycleSundayStartUtc(now: Date): Date {
  const wall = trWallClock(now);
  const daysSinceSunday = wall.getUTCDay(); // 0 = Sunday
  const sundayWall = new Date(
    Date.UTC(wall.getUTCFullYear(), wall.getUTCMonth(), wall.getUTCDate() - daysSinceSunday, 0, 0, 0, 0)
  );
  return fromTrWallClock(sundayWall);
}

/// EN: Monday 08:00 Turkey-time the day after [sundayStartUtc].
/// TR: [sundayStartUtc]'den bir gün sonraki Pazartesi 08:00, Türkiye saati.
export function mondayEightAmUtc(sundayStartUtc: Date): Date {
  const wall = trWallClock(sundayStartUtc);
  const mondayWall = new Date(Date.UTC(wall.getUTCFullYear(), wall.getUTCMonth(), wall.getUTCDate() + 1, 8, 0, 0, 0));
  return fromTrWallClock(mondayWall);
}

export function registrationWindow(sundayStartUtc: Date): { opensAt: Date; closesAt: Date } {
  const opensAt = sundayStartUtc;
  const closesAt = new Date(mondayEightAmUtc(sundayStartUtc).getTime() - REGISTRATION_CLOSE_BUFFER_MS);
  return { opensAt, closesAt };
}

/// EN: [rounds]-length list of kickoff times starting at [mondayEightAmUtc]
/// itself (round 1), then 20:00 the same day (round 2), then 08:00/20:00 on
/// each following day — the project owner's "2 rounds a day" cadence.
/// TR: [mondayEightAmUtc]'nin kendisinden başlayan (1. tur), sonra aynı gün
/// 20:00 (2. tur), sonra her sonraki günde 08:00/20:00 olan
/// [rounds]-uzunluğunda kickoff zamanları listesi — proje sahibinin
/// "günde 2 tur" ritmi.
export function roundScheduleAt(mondayEightAmUtc: Date, rounds: number): Date[] {
  const schedule: Date[] = [];
  for (let r = 0; r < rounds; r++) {
    const dayOffset = Math.floor(r / 2);
    const isEvening = r % 2 === 1;
    schedule.push(
      new Date(mondayEightAmUtc.getTime() + dayOffset * 24 * 3600 * 1000 + (isEvening ? 12 * 3600 * 1000 : 0))
    );
  }
  return schedule;
}

/// EN: Deterministic season id from its Sunday anchor (Turkey-local date),
/// so concurrent /tournament/register calls that both need to ensure "this
/// week's season doc" exists always agree on its id without a coordinating
/// read first.
/// TR: Pazar çapasından (Türkiye-yerel tarih) deterministik sezon id'si,
/// böylece "bu haftanın sezon dokümanı"nın var olduğundan emin olması
/// gereken eşzamanlı /tournament/register çağrıları önce koordine edici bir
/// okuma yapmadan her zaman id'sinde anlaşır.
export function seasonIdForSunday(sundayStartUtc: Date): string {
  const wall = trWallClock(sundayStartUtc);
  const y = wall.getUTCFullYear();
  const m = String(wall.getUTCMonth() + 1).padStart(2, "0");
  const d = String(wall.getUTCDate()).padStart(2, "0");
  return `t-${y}-${m}-${d}`;
}

function docPath(projectId: string, path: string): string {
  return `projects/${projectId}/databases/(default)/documents/${path}`;
}

/// EN: Writes an arbitrarily large list of Firestore `writes` in bounded
/// [MAX_WRITES_PER_TRANSITION]-sized commits, sequentially. This is how this
/// module supports brackets bigger than one commit can hold (see this
/// file's header on why a single commit is capped) WITHOUT capping the
/// bracket itself down to [MAX_BRACKET_SIZE] the way an earlier version of
/// this file did — that approach silently stalled tournaments once
/// registration exceeded ~512 clubs, which the project owner correctly
/// rejected as "yetersiz" once the actual number (512, derived from the
/// project owner's requested 16384 without this chunking) was explained.
/// Each chunk here is intentionally a set of independent, idempotent
/// `update` writes to deterministic document paths (never `create`-only, no
/// `currentDocument` precondition) — re-running this after a partial
/// failure (a crashed Worker, a timed-out subrequest) just re-writes the
/// same content to the same paths, which is a no-op difference. Callers are
/// responsible for gating the ACTUAL state transition (season status,
/// currentRound, reward grants) behind one final small precondition-guarded
/// commit AFTER every chunk here has succeeded — see
/// [tryCloseRegistrationAndGenerateBracket] and [tryResolveDueRounds] for
/// that pattern.
/// TR: Firestore `writes`'lerden oluşan keyfi büyüklükte bir listeyi,
/// sınırlı [MAX_WRITES_PER_TRANSITION] boyutlu commit'lerle, sıralı olarak
/// yazar. Bu modülün, braket'i (bu dosyanın başlığında neden tek bir
/// commit'in sınırlı olduğuna bakın) tek bir commit'in kaldırabileceğinden
/// büyük braketleri, bu dosyanın önceki bir sürümünün yaptığı gibi braket'in
/// kendisini [MAX_BRACKET_SIZE]'a sabitlemeDEN nasıl desteklediğidir — o
/// yaklaşım, kayıt ~512 kulübü geçtiğinde turnuvaları sessizce
/// tıkıyordu, ki gerçek sayı (bu chunking olmadan proje sahibinin istediği
/// 16384'ten türetilmiş 512) açıklandığında proje sahibi bunu haklı olarak
/// "yetersiz" diye reddetti. Buradaki her chunk, bilerek deterministik
/// doküman yollarına bağımsız, idempotent `update` yazmalarından oluşur
/// (asla sadece-oluşturma değil, `currentDocument` ön koşulu yok) — kısmi
/// bir başarısızlıktan sonra (çökmüş bir Worker, zaman aşımına uğramış bir
/// alt istek) bunu tekrar çalıştırmak, aynı içeriği aynı yollara yeniden
/// yazar, bu da bir fark yaratmayan bir işlemdir. Çağıranlar, ASIL durum
/// geçişini (sezon durumu, currentRound, ödül verme) buradaki her chunk
/// başarılı olduktan SONRA gelen tek, küçük, ön-koşul-korumalı bir commit'in
/// arkasına kilitlemekten sorumludur — bu desen için
/// [tryCloseRegistrationAndGenerateBracket] ve [tryResolveDueRounds]'a
/// bakın.
async function commitInChunks({
  accessToken,
  projectId,
  writes,
}: {
  accessToken: string;
  projectId: string;
  writes: unknown[];
}): Promise<void> {
  for (let start = 0; start < writes.length; start += MAX_WRITES_PER_TRANSITION) {
    const chunk = writes.slice(start, start + MAX_WRITES_PER_TRANSITION);
    await commit({ accessToken, projectId, writes: chunk });
  }
}

// ---------------------------------------------------------------------
// POST /tournament/register
// ---------------------------------------------------------------------

export class RegistrationWindowClosedError extends Error {}
export class NotEligibleForTournamentError extends Error {}
export class TournamentFullError extends Error {}

/// EN: The real, server-computed replacement for the old client-supplied
/// squadAverageRating (see [registerForTournament]'s header for why trusting
/// the client here was a real diamond-farming exploit). Averages
/// `overallRating` across the club's own clubs/{clubId}/players documents —
/// the same field this project's own MatchEngine.generateOpponentSquad
/// reasoning already treats as the ground truth for squad strength. Falls
/// back to a neutral 50 for the (should-never-happen) case of a club with no
/// player documents yet, so registration can't hard-fail on a data
/// inconsistency.
/// TR: Eski client-tarafından sağlanan squadAverageRating'in gerçek,
/// sunucu tarafında hesaplanan yerine geçeni (client'a burada güvenmenin
/// neden gerçek bir elmas-çiftlik istismarı olduğu için
/// [registerForTournament]'ın başlığına bakın). Kulübün kendi
/// clubs/{clubId}/players dokümanları genelinde `overallRating`'i
/// ortalar — bu projenin kendi MatchEngine.generateOpponentSquad
/// mantığının kadro gücü için zaten temel gerçek olarak ele aldığı aynı
/// alan. (Asla olmaması gereken) henüz hiç oyuncu dokümanı olmayan bir
/// kulüp durumu için nötr bir 50'ye düşer, böylece kayıt bir veri
/// tutarsızlığında sert şekilde başarısız olamaz.
async function computeServerSideSquadAverageRating({
  accessToken,
  projectId,
  clubId,
}: {
  accessToken: string;
  projectId: string;
  clubId: string;
}): Promise<number> {
  const players = await runCollectionQuery({
    accessToken,
    projectId,
    parentPath: `clubs/${clubId}`,
    collectionId: "players",
  });
  if (players.length === 0) return 50;

  const total = players.reduce((sum, p) => sum + ((p.fields.overallRating as number | undefined) ?? 50), 0);
  return Math.round(total / players.length);
}

export interface RegisterRequest {
  clubId: string;
  clubName: string;
  /// EN: DEPRECATED / IGNORED — kept only so an old client build doesn't
  /// fail JSON validation; see this function's header for why the value
  /// actually stored is always computed server-side now.
  /// TR: KULLANILMIYOR / YOK SAYILIYOR — sadece eski bir client derlemesinin
  /// JSON doğrulamasında başarısız olmaması için tutuluyor; asıl kaydedilen
  /// değerin artık neden her zaman sunucu tarafında hesaplandığı için bu
  /// fonksiyonun başlığına bakın.
  squadAverageRating: number;
}

/// EN: Validates the registration window + Platinum eligibility, then
/// records [request.clubId]'s entry for the current Sunday-anchored season
/// (creating the season document on first registration of the week).
/// League eligibility is checked against the club's OWN Firestore document
/// (never trusted from the client — a forged "I'm Platinum" would be a real
/// competitive-integrity issue). The stored squadAverageRating is likewise
/// computed here from the club's OWN clubs/{clubId}/players documents, NOT
/// taken from [request.squadAverageRating] (that field is ignored) — an
/// earlier version of this function trusted the client-supplied value on
/// the theory that it "only affects how tough a bot this club is paired
/// against", but [simulateMatch]/[simulateOnlineMatch] actually use this
/// same rating as BOTH sides' strength in every match, bot or real. A
/// forged high rating would therefore let a club steamroll genuine human
/// opponents too and walk away with [TOURNAMENT_WINNER_REWARD]'s diamonds —
/// exactly the class of client-influenced-currency issue this project's
/// wallet.diamonds Firestore rule otherwise exists to prevent everywhere
/// else. Idempotent: registering twice (a double-tap, or a retried request)
/// is a no-op, not an error.
/// TR: Kayıt penceresini + Platin uygunluğunu doğrular, sonra
/// [request.clubId]'nin kaydını mevcut Pazar-çapalı sezon için kaydeder
/// (haftanın ilk kaydında sezon dokümanını oluşturur). Lig uygunluğu
/// kulübün KENDİ Firestore dokümanına karşı kontrol edilir (asla client'tan
/// güvenilmez — sahte bir "Platin'im" gerçek bir rekabetçi bütünlük sorunu
/// olurdu). Kaydedilen squadAverageRating da aynı şekilde burada kulübün
/// KENDİ clubs/{clubId}/players dokümanlarından hesaplanır,
/// [request.squadAverageRating]'den ALINMAZ (o alan yok sayılır) — bu
/// fonksiyonun önceki bir sürümü, client-tarafından sağlanan değere "sadece
/// bu kulübün ne kadar zorlu bir botla eşleştirileceğini etkiler" teorisiyle
/// güveniyordu, ama [simulateMatch]/[simulateOnlineMatch] aslında bu aynı
/// ratingi her maçta (bot ya da gerçek) İKİ TARAFIN gücü olarak kullanıyor.
/// Sahte yüksek bir rating, bu yüzden bir kulübün gerçek insan rakiplerini
/// de ezip geçmesine ve [TOURNAMENT_WINNER_REWARD]'ın elmaslarıyla
/// uzaklaşmasına izin verirdi — tam olarak bu projenin wallet.diamonds
/// Firestore kuralının başka her yerde önlemeye çalıştığı client-etkili-
/// para-birimi sorunu sınıfı. Idempotent: iki kez kayıt olmak (çift dokunma,
/// ya da yeniden denenen bir istek) bir hata değil, no-op'tur.
export async function registerForTournament({
  accessToken,
  projectId,
  request,
}: {
  accessToken: string;
  projectId: string;
  request: RegisterRequest;
}): Promise<{ seasonId: string }> {
  const now = new Date();
  const sunday = currentCycleSundayStartUtc(now);
  const { opensAt, closesAt } = registrationWindow(sunday);
  if (now < opensAt || now >= closesAt) {
    throw new RegistrationWindowClosedError();
  }

  const club = await getDocumentFields({ accessToken, projectId, path: `clubs/${request.clubId}` });
  const leagueType = (club?.currentLeague as Record<string, unknown> | undefined)?.type as string | undefined;
  if (!isEligibleLeagueTypeCode(leagueType)) {
    throw new NotEligibleForTournamentError();
  }
  const clubName = (club?.name as string | undefined) ?? request.clubName;
  const squadAverageRating = await computeServerSideSquadAverageRating({ accessToken, projectId, clubId: request.clubId });

  const seasonId = seasonIdForSunday(sunday);
  const existingRegistrations = await runCollectionQuery({
    accessToken,
    projectId,
    parentPath: `tournamentSeasons/${seasonId}`,
    collectionId: "registrations",
  });
  if (existingRegistrations.some((r) => r.id === request.clubId)) {
    return { seasonId };
  }
  if (existingRegistrations.length >= MAX_BRACKET_SIZE) {
    throw new TournamentFullError();
  }

  // EN/TR: Create-only season doc — ignore "already exists" (another club
  // registered first this week); every caller computes identical field
  // values from the pure schedule math above, so a race here is harmless.
  try {
    await commit({
      accessToken,
      projectId,
      writes: [
        {
          update: {
            name: docPath(projectId, `tournamentSeasons/${seasonId}`),
            fields: toFirestoreFields({
              status: "registration",
              registrationOpensAt: opensAt,
              registrationClosesAt: closesAt,
              bracketSize: 0,
              currentRound: 0,
            }),
          },
          currentDocument: { exists: false },
        },
      ],
    });
  } catch (error) {
    if (!(error instanceof PurchaseAlreadyProcessedError)) throw error;
  }

  try {
    await commit({
      accessToken,
      projectId,
      writes: [
        {
          update: {
            name: docPath(projectId, `tournamentSeasons/${seasonId}/registrations/${request.clubId}`),
            fields: toFirestoreFields({
              clubName,
              squadAverageRating,
              registeredAt: now,
            }),
          },
          currentDocument: { exists: false },
        },
      ],
    });
  } catch (error) {
    if (!(error instanceof PurchaseAlreadyProcessedError)) throw error;
  }

  return { seasonId };
}

// ---------------------------------------------------------------------
// POST /tournament/advance
// ---------------------------------------------------------------------

interface SlotClub {
  id: string;
  name: string;
  isBot: boolean;
  rating: number;
}

function describeSlot(seed: number, sorted: { id: string; name: string; rating: number }[], seasonId: string): SlotClub {
  if (seed <= sorted.length) {
    const c = sorted[seed - 1];
    return { id: c.id, name: c.name, isBot: false, rating: c.rating };
  }
  // EN/TR: Placeholder rating (50) — overwritten below once paired against
  // a real opponent (see standardSeedOrder's header for why a bot can never
  // end up paired against another bot in round 1).
  return { id: `bot-${seasonId}-${seed}`, name: randomBotName(seed), isBot: true, rating: 50 };
}

function walletIncrementWrite(projectId: string, clubId: string, diamonds: number, softCurrency: number) {
  return {
    transform: {
      document: docPath(projectId, `clubs/${clubId}/wallet/current`),
      fieldTransforms: [
        { fieldPath: "diamonds", increment: { integerValue: String(diamonds) } },
        { fieldPath: "softCurrency", increment: { integerValue: String(softCurrency) } },
      ],
    },
  };
}

/// EN: Repurposes trophies/online_tournament.onlineCount's MEANING (Faz 16
/// incremented it every 5 online wins; Faz 19 increments it by exactly 1
/// per tournament WON) while keeping the same field name/path, so no
/// firestore.rules change is needed — its existing rule already only lets
/// this Worker's privileged access increase it.
/// TR: trophies/online_tournament.onlineCount'un ANLAMINI yeniden kullanır
/// (Faz 16 her 5 online galibiyette artırıyordu; Faz 19 turnuva başına
/// KAZANILDIĞINDA tam olarak 1 artırır) aynı alan adı/yolunu korurken, bu
/// yüzden firestore.rules değişikliği gerekmez — mevcut kuralı zaten sadece
/// bu Worker'ın ayrıcalıklı erişiminin onu artırmasına izin veriyor.
function trophyIncrementWrite(projectId: string, clubId: string) {
  return {
    transform: {
      document: docPath(projectId, `clubs/${clubId}/trophies/online_tournament`),
      fieldTransforms: [{ fieldPath: "onlineCount", increment: { integerValue: "1" } }],
    },
  };
}

/// EN: Closes registration and generates round 1 of the bracket for one
/// season whose registrationClosesAt has passed and which is still in
/// "registration" status. Returns true if it made progress (including the
/// "nobody registered" case, which closes the season out immediately with
/// no bracket). No-ops (returns false) if the window hasn't closed yet, or
/// if a write failed partway (safe to just retry on the next opportunistic
/// call — see [commitInChunks]'s header for why that's always safe here).
/// Bracket size is NOT capped by how many writes fit in one commit — see
/// [commitInChunks].
/// TR: Kayıtları kapatır ve registrationClosesAt'ı geçmiş ve hâlâ
/// "registration" durumunda olan bir sezon için braket'in 1. turunu üretir.
/// İlerleme kaydettiyse true döner (braket olmadan sezonu hemen kapatan
/// "kimse kayıt olmadı" durumu dahil). Pencere henüz kapanmadıysa, ya da bir
/// yazma yarıda başarısız olduysa no-op yapar (false döner) — bir sonraki
/// fırsatçı çağrıda yeniden denemek her zaman güvenlidir (bunun neden her
/// zaman güvenli olduğu için [commitInChunks]'ın başlığına bakın). Braket
/// boyutu, tek bir commit'e kaç yazmanın sığdığıyla sınırlı DEĞİLDİR — bkz.
/// [commitInChunks].
async function tryCloseRegistrationAndGenerateBracket({
  accessToken,
  projectId,
  seasonId,
  season,
  now,
}: {
  accessToken: string;
  projectId: string;
  seasonId: string;
  season: { fields: Record<string, unknown>; updateTime: string };
  now: Date;
}): Promise<boolean> {
  const closesAt = new Date(season.fields.registrationClosesAt as string);
  if (now < closesAt) return false;

  const registrations = await runCollectionQuery({
    accessToken,
    projectId,
    parentPath: `tournamentSeasons/${seasonId}`,
    collectionId: "registrations",
  });

  if (registrations.length === 0) {
    // EN/TR: Report success (true) only if the commit genuinely happened —
    // returning true on a swallowed failure would make advanceTournament
    // record this season as "processed" for this call's response even
    // though the document was never actually updated. A caught failure
    // here just means "no-op this time, the next opportunistic call
    // retries it", same as every other no-op path in this file.
    try {
      await commit({
        accessToken,
        projectId,
        writes: [
          {
            update: {
              name: docPath(projectId, `tournamentSeasons/${seasonId}`),
              fields: toFirestoreFields({ status: "finished", bracketSize: 0, currentRound: 0 }),
            },
            updateMask: { fieldPaths: ["status", "bracketSize", "currentRound"] },
            currentDocument: { updateTime: season.updateTime },
          },
        ],
      });
      return true;
    } catch (error) {
      console.error("tournament: no-registrant close failed (will retry)", error);
      return false;
    }
  }

  const sorted = registrations
    .map((r) => ({
      id: r.id,
      name: r.fields.clubName as string,
      rating: r.fields.squadAverageRating as number,
    }))
    .sort((a, b) => b.rating - a.rating);

  const bracketSize = nextPowerOfTwo(sorted.length);
  const seedOrder = standardSeedOrder(bracketSize);
  const rounds = totalRounds(bracketSize);
  const mondayEightAm = new Date(closesAt.getTime() + REGISTRATION_CLOSE_BUFFER_MS);
  const schedule = roundScheduleAt(mondayEightAm, rounds);

  const half = bracketSize / 2;

  const matchWrites: unknown[] = [];
  for (let i = 0; i < half; i++) {
    const a = describeSlot(seedOrder[2 * i], sorted, seasonId);
    const b = describeSlot(seedOrder[2 * i + 1], sorted, seasonId);
    if (a.isBot && !b.isBot) a.rating = scatterBotRating(b.rating, Math.random);
    if (b.isBot && !a.isBot) b.rating = scatterBotRating(a.rating, Math.random);

    matchWrites.push({
      update: {
        name: docPath(projectId, `tournamentSeasons/${seasonId}/matches/r1_s${i}`),
        fields: toFirestoreFields({
          round: 1,
          slot: i,
          clubAId: a.id,
          clubAName: a.name,
          clubAIsBot: a.isBot,
          clubARating: a.rating,
          clubBId: b.id,
          clubBName: b.name,
          clubBIsBot: b.isBot,
          clubBRating: b.rating,
        }),
      },
    });
  }

  // EN: Write every round-1 match doc FIRST, in bounded chunks (see
  //     [commitInChunks]'s header) — idempotent, no precondition, safe to
  //     retry from scratch if interrupted partway. Only once every match
  //     doc genuinely exists do we flip the season to "active" — that flip
  //     is the actual commit point, still gated by the SAME
  //     `currentDocument.updateTime` precondition as before, so two
  //     concurrent /tournament/advance calls still can't both "win" this
  //     phase transition (the loser's chunks harmlessly re-wrote the same
  //     match docs; only one of them gets to flip the season doc).
  // TR: Her 1. tur maç dokümanını ÖNCE, sınırlı chunk'larla yazar (bkz.
  //     [commitInChunks]'ın başlığı) — idempotent, ön koşulsuz, yarıda
  //     kesilirse baştan tekrar denemek güvenli. Sadece her maç dokümanı
  //     gerçekten var olduktan sonra sezonu "active"e çeviririz — bu çevirme
  //     asıl commit noktasıdır, hâlâ öncekiyle aynı
  //     `currentDocument.updateTime` ön koşuluyla korunur, bu yüzden iki
  //     eşzamanlı /tournament/advance çağrısı yine bu faz geçişini ikisi de
  //     "kazanamaz" (kaybedenin chunk'ları aynı maç dokümanlarını zararsızca
  //     yeniden yazmıştır; sadece biri sezon dokümanını çevirebilir).
  try {
    await commitInChunks({ accessToken, projectId, writes: matchWrites });
  } catch (error) {
    console.error(`tournament: season ${seasonId} bracket match chunk failed (will retry)`, error);
    return false;
  }

  // EN: Caught, not left to propagate — most commonly this fails because a
  //     concurrent /tournament/advance call already won this exact phase
  //     transition (the `currentDocument.updateTime` precondition is what
  //     makes that race safe, per this file's header), which is a normal,
  //     expected no-op here, not a real error. Letting it throw would abort
  //     advanceTournament's whole per-season loop (see that function),
  //     silently skipping every OTHER due season in the same request.
  // TR: Yayılmaya bırakılmaz, yakalanır — bunun en yaygın sebebi, eşzamanlı
  //     bir /tournament/advance çağrısının bu tam faz geçişini zaten
  //     kazanmış olmasıdır (`currentDocument.updateTime` ön koşulu bu yarışı
  //     güvenli kılan şeydir, bu dosyanın başlığına bakın) — burada normal,
  //     beklenen bir no-op'tur, gerçek bir hata değil. Fırlatılmaya
  //     bırakmak, advanceTournament'ın tüm sezon-başına döngüsünü
  //     (o fonksiyona bakın) iptal eder, aynı istekteki DİĞER her gecikmiş
  //     sezonu sessizce atlardı.
  try {
    await commit({
      accessToken,
      projectId,
      writes: [
        {
          update: {
            name: docPath(projectId, `tournamentSeasons/${seasonId}`),
            fields: toFirestoreFields({
              status: "active",
              bracketSize,
              currentRound: 1,
              roundScheduleAt: schedule,
            }),
          },
          updateMask: { fieldPaths: ["status", "bracketSize", "currentRound", "roundScheduleAt"] },
          currentDocument: { updateTime: season.updateTime },
        },
      ],
    });
  } catch (error) {
    console.error(`tournament: season ${seasonId} bracket activation commit failed (will retry)`, error);
    return false;
  }

  return true;
}

/// EN: Resolves every round of an "active" season whose scheduled kickoff
/// has already passed (looping, since a season left unopened for a few
/// days can have several due rounds at once), advancing winners into the
/// next round's matches or, on the final round, finishing the season and
/// granting rewards. Returns true if it advanced at least one round. Round
/// size is NOT capped by how many writes fit in one commit — see
/// [commitInChunks].
/// TR: Zamanlanmış kickoff'u zaten geçmiş "active" bir sezonun her turunu
/// çözer (döngüyle, çünkü birkaç gün açılmamış bir sezonun aynı anda birkaç
/// gecikmiş turu olabilir), kazananları sonraki turun maçlarına ilerletir
/// ya da, final turunda, sezonu bitirir ve ödülleri verir. En az bir tur
/// ilerlettiyse true döner. Tur boyutu, tek bir commit'e kaç yazmanın
/// sığdığıyla sınırlı DEĞİLDİR — bkz. [commitInChunks].
async function tryResolveDueRounds({
  accessToken,
  projectId,
  seasonId,
  now,
}: {
  accessToken: string;
  projectId: string;
  seasonId: string;
  now: Date;
}): Promise<boolean> {
  let advancedAny = false;

  // eslint-disable-next-line no-constant-condition
  while (true) {
    const seasonDoc = await getDocumentWithMeta({ accessToken, projectId, path: `tournamentSeasons/${seasonId}` });
    if (!seasonDoc || seasonDoc.fields.status !== "active") return advancedAny;

    const currentRound = seasonDoc.fields.currentRound as number;
    const schedule = (seasonDoc.fields.roundScheduleAt as string[]) ?? [];
    const rounds = schedule.length;
    if (currentRound < 1 || currentRound > rounds) return advancedAny;

    const dueAt = new Date(schedule[currentRound - 1]);
    if (now < dueAt) return advancedAny;

    const matches = await runCollectionQuery({
      accessToken,
      projectId,
      parentPath: `tournamentSeasons/${seasonId}`,
      collectionId: "matches",
      where: { fieldPath: "round", op: "EQUAL", value: currentRound },
    });
    matches.sort((x, y) => (x.fields.slot as number) - (y.fields.slot as number));
    if (matches.length === 0) return advancedAny;

    const results: { winner: SlotClub; loser: SlotClub }[] = [];
    const matchWrites: unknown[] = [];

    for (const m of matches) {
      const f = m.fields;
      const clubA: SlotClub = {
        id: f.clubAId as string,
        name: f.clubAName as string,
        isBot: f.clubAIsBot as boolean,
        rating: f.clubARating as number,
      };
      const clubB: SlotClub = {
        id: f.clubBId as string,
        name: f.clubBName as string,
        isBot: f.clubBIsBot as boolean,
        rating: f.clubBRating as number,
      };

      if (f.winnerId) {
        const winner = f.winnerId === clubA.id ? clubA : clubB;
        const loser = winner === clubA ? clubB : clubA;
        results.push({ winner, loser });
        continue;
      }

      const outcome = simulateOnlineMatch(clubA.rating, clubB.rating, Math.random);
      let aWins = outcome.scoreA > outcome.scoreB;
      if (outcome.scoreA === outcome.scoreB) {
        // EN/TR: Knockout tie-break placeholder — no extra-time/penalty
        // shootout simulation yet, the higher-rated squad advances on a
        // draw, a coin flip if ratings also tie.
        aWins = clubA.rating === clubB.rating ? Math.random() < 0.5 : clubA.rating > clubB.rating;
      }
      const winner = aWins ? clubA : clubB;
      const loser = aWins ? clubB : clubA;
      results.push({ winner, loser });

      matchWrites.push({
        update: {
          name: docPath(projectId, `tournamentSeasons/${seasonId}/matches/${m.id}`),
          fields: toFirestoreFields({
            round: currentRound,
            slot: f.slot as number,
            clubAId: clubA.id,
            clubAName: clubA.name,
            clubAIsBot: clubA.isBot,
            clubARating: clubA.rating,
            clubBId: clubB.id,
            clubBName: clubB.name,
            clubBIsBot: clubB.isBot,
            clubBRating: clubB.rating,
            homeScore: outcome.scoreA,
            awayScore: outcome.scoreB,
            winnerId: winner.id,
            winnerName: winner.name,
            winnerIsBot: winner.isBot,
            winnerRating: winner.rating,
            playedAt: now,
          }),
        },
      });
    }

    // EN: Split in two, unlike a single "extraWrites" list, because they
    //     have different safety requirements (see the big comment below,
    //     right before they're actually committed): [nextRoundMatchWrites]
    //     is idempotent/retry-safe and gets chunked together with
    //     [matchWrites]; [rewardWrites] is NOT idempotent (Firestore
    //     `increment` transforms) and must land in the one final
    //     precondition-guarded commit only, exactly once.
    // TR: Tek bir "extraWrites" listesinden farklı olarak ikiye ayrılır,
    //     çünkü farklı güvenlik gereksinimleri var (asıl commit
    //     edildikleri yerin hemen öncesindeki büyük yoruma bakın):
    //     [nextRoundMatchWrites] idempotent/tekrar-denemeye-güvenlidir ve
    //     [matchWrites] ile birlikte chunk'lanır; [rewardWrites] idempotent
    //     DEĞİLDİR (Firestore `increment` transform'ları) ve sadece tek
    //     final ön-koşul-korumalı commit'e, tam olarak bir kez düşmelidir.
    const nextRoundMatchWrites: unknown[] = [];
    const rewardWrites: unknown[] = [];
    let seasonFields: Record<string, unknown>;
    let seasonMask: string[];

    if (currentRound === rounds) {
      const championship = results[0];
      seasonFields = {
        status: "finished",
        winnerId: championship.winner.id,
        winnerName: championship.winner.name,
        runnerUpId: championship.loser.id,
        runnerUpName: championship.loser.name,
      };
      seasonMask = ["status", "winnerId", "winnerName", "runnerUpId", "runnerUpName"];

      if (!championship.winner.isBot) {
        rewardWrites.push(
          walletIncrementWrite(
            projectId,
            championship.winner.id,
            TOURNAMENT_WINNER_REWARD.diamonds,
            TOURNAMENT_WINNER_REWARD.softCurrency
          ),
          trophyIncrementWrite(projectId, championship.winner.id)
        );
      }
      if (!championship.loser.isBot) {
        rewardWrites.push(
          walletIncrementWrite(
            projectId,
            championship.loser.id,
            TOURNAMENT_RUNNER_UP_REWARD.diamonds,
            TOURNAMENT_RUNNER_UP_REWARD.softCurrency
          )
        );
      }
    } else {
      const half = results.length / 2;
      for (let i = 0; i < half; i++) {
        const a = results[2 * i].winner;
        const b = results[2 * i + 1].winner;
        nextRoundMatchWrites.push({
          update: {
            name: docPath(projectId, `tournamentSeasons/${seasonId}/matches/r${currentRound + 1}_s${i}`),
            fields: toFirestoreFields({
              round: currentRound + 1,
              slot: i,
              clubAId: a.id,
              clubAName: a.name,
              clubAIsBot: a.isBot,
              clubARating: a.rating,
              clubBId: b.id,
              clubBName: b.name,
              clubBIsBot: b.isBot,
              clubBRating: b.rating,
            }),
          },
        });
      }
      seasonFields = { currentRound: currentRound + 1 };
      seasonMask = ["currentRound"];
    }

    // EN: Two phases, same reasoning as
    //     [tryCloseRegistrationAndGenerateBracket]'s chunk-then-flip split
    //     (see [commitInChunks]'s header): first durably write this round's
    //     match RESULTS (matchWrites — only for matches simulated fresh
    //     just now; already-decided matches were already skipped above via
    //     the `if (f.winnerId)` branch, so re-running this after a partial
    //     failure never re-simulates — and never double-decides — a match)
    //     and next round's freshly-created match docs (extraWrites, only
    //     for a non-final round), in bounded chunks — idempotent,
    //     retry-safe. ONLY THEN does the season doc get its actual state
    //     transition (currentRound++, or the final "finished" + reward
    //     grants), in one small commit gated by the SAME
    //     `currentDocument.updateTime` precondition as before. This keeps
    //     reward-granting exactly-once even though match processing is
    //     chunked: [walletIncrementWrite]/[trophyIncrementWrite] are
    //     non-idempotent Firestore `increment` transforms, so they must
    //     stay in this final precondition-guarded commit, never in an
    //     earlier retry-safe chunk (see [extraWrites]' construction above —
    //     the championship branch never puts reward writes there for
    //     exactly this reason, they're added directly to this final commit
    //     below instead).
    // TR: İki aşama, [tryCloseRegistrationAndGenerateBracket]'ın chunk-
    //     sonra-çevir ayrımıyla aynı gerekçe (bkz. [commitInChunks]'ın
    //     başlığı): önce bu turun maç SONUÇLARINI (matchWrites — sadece az
    //     önce taze simüle edilenler; zaten karara bağlanmış maçlar
    //     yukarıda `if (f.winnerId)` dalıyla zaten atlandı, bu yüzden kısmi
    //     bir başarısızlıktan sonra bunu tekrar çalıştırmak bir maçı asla
    //     yeniden simüle etmez — ve asla iki kez karara bağlamaz) ve
    //     sonraki turun taze oluşturulan maç dokümanlarını (extraWrites,
    //     sadece final-olmayan bir tur için), sınırlı chunk'larla kalıcı
    //     olarak yazarız — idempotent, tekrar denemeye güvenli. SADECE O
    //     ZAMAN sezon dokümanı asıl durum geçişini alır (currentRound++, ya
    //     da final "finished" + ödül verme), öncekiyle aynı
    //     `currentDocument.updateTime` ön koşuluyla korunan tek, küçük bir
    //     commit'te. Bu, maç işleme chunk'lara bölünmüş olsa bile ödül
    //     vermeyi tam-olarak-bir-kez tutar:
    //     [walletIncrementWrite]/[trophyIncrementWrite] idempotent OLMAYAN
    //     Firestore `increment` transform'larıdır, bu yüzden bu final ön-
    //     koşul-korumalı commit'te kalmalıdır, asla önceki tekrar-denemeye-
    //     güvenli bir chunk'ta değil (bkz. yukarıdaki [extraWrites]'ın
    //     inşası — şampiyonluk dalı tam olarak bu yüzden ödül yazmalarını
    //     asla oraya koymaz, bunun yerine doğrudan aşağıdaki bu final
    //     commit'e eklenirler).
    try {
      await commitInChunks({ accessToken, projectId, writes: [...matchWrites, ...nextRoundMatchWrites] });
    } catch (error) {
      console.error(`tournament: season ${seasonId} round ${currentRound} match chunk failed (will retry)`, error);
      return advancedAny;
    }

    try {
      await commit({
        accessToken,
        projectId,
        writes: [
          {
            update: {
              name: docPath(projectId, `tournamentSeasons/${seasonId}`),
              fields: toFirestoreFields(seasonFields),
            },
            updateMask: { fieldPaths: seasonMask },
            currentDocument: { updateTime: seasonDoc.updateTime },
          },
          ...rewardWrites,
        ],
      });
    } catch (error) {
      // EN/TR: Either a genuine failure, or another overlapping /advance
      // call already won this exact transition (updateTime precondition
      // mismatch) — either way, safe to stop and let a later call retry.
      console.error(`tournament: season ${seasonId} round ${currentRound} commit failed (will retry)`, error);
      return advancedAny;
    }

    advancedAny = true;
  }
}

export interface AdvanceResult {
  processedSeasonIds: string[];
}

/// EN: The opportunistic /tournament/advance entry point — see this file's
/// header. Safe to call as often as any client likes; each call scans for
/// any season currently in "registration" or "active" status and pushes
/// each one forward by whatever phase transition(s) are due, or does
/// nothing if none are.
/// TR: Fırsatçı /tournament/advance giriş noktası — bkz. bu dosyanın
/// başlığı. Herhangi bir client'ın istediği sıklıkta çağırması güvenlidir;
/// her çağrı şu an "registration" ya da "active" durumundaki her sezonu
/// tarar ve her birini gereken faz geçişi(leri) kadar ileri iter, ya da
/// hiçbiri gerekmiyorsa hiçbir şey yapmaz.
export async function advanceTournament({
  accessToken,
  projectId,
}: {
  accessToken: string;
  projectId: string;
}): Promise<AdvanceResult> {
  const now = new Date();
  const processed: string[] = [];

  const registrationSeasons = await runCollectionQuery({
    accessToken,
    projectId,
    collectionId: "tournamentSeasons",
    where: { fieldPath: "status", op: "EQUAL", value: "registration" },
  });
  // EN: Each season is handled independently, and a failure processing one
  //     must never abort the others in the same batch — this endpoint is
  //     called opportunistically by whichever club happens to open the
  //     tournament screen next, so a single stuck/erroring season
  //     shouldn't make every OTHER due season invisible to every other
  //     club's client until someone happens to retry at just the right
  //     moment.
  // TR: Her sezon bağımsız olarak ele alınır, ve birini işlerken oluşan bir
  //     hata aynı partideki diğerlerini asla iptal etmemeli — bu endpoint
  //     turnuva ekranını bir sonraki açan herhangi bir kulüp tarafından
  //     fırsatçı şekilde çağrılır, bu yüzden tek bir takılmış/hata veren
  //     sezon, birisi tam doğru anda tekrar denemedikçe DİĞER her gecikmiş
  //     sezonu her diğer kulübün client'ından görünmez yapmamalı.
  for (const season of registrationSeasons) {
    try {
      const progressed = await tryCloseRegistrationAndGenerateBracket({
        accessToken,
        projectId,
        seasonId: season.id,
        season,
        now,
      });
      if (progressed) processed.push(season.id);
    } catch (error) {
      console.error(`tournament: registration-phase advance failed for season ${season.id}`, error);
    }
  }

  const activeSeasons = await runCollectionQuery({
    accessToken,
    projectId,
    collectionId: "tournamentSeasons",
    where: { fieldPath: "status", op: "EQUAL", value: "active" },
  });
  for (const season of activeSeasons) {
    try {
      const progressed = await tryResolveDueRounds({ accessToken, projectId, seasonId: season.id, now });
      if (progressed) processed.push(season.id);
    } catch (error) {
      console.error(`tournament: active-phase advance failed for season ${season.id}`, error);
    }
  }

  return { processedSeasonIds: processed };
}
