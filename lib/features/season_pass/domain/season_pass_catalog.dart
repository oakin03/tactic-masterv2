// EN: Static season pass configuration (Faz 14): how much XP a tier costs,
//     how many tiers exist, the free/premium softCurrency reward at each
//     tier, and the real-money product id the premium track is unlocked
//     with. Hardcoded Dart constants rather than Firestore, same reasoning
//     as pack_catalog.dart (no server to keep numbers secret from, this
//     project has no Cloud Functions — see functions/src/index.ts). Reward
//     amounts are the developer's placeholder per the project plan, tuned after
//     user playtesting; deliberately softCurrency-only (never diamonds) on
//     BOTH tracks, including premium — a season-pass reward is a client
//     write, and the wallet rule in firestore.rules never lets a client
//     write increase diamonds no matter which track it comes from (see
//     that rule's header comment), so even a paid-for premium tier can only
//     ever hand out the currency the client is actually allowed to grant
//     itself.
// TR: Statik pass sistemi ayarları (Faz 14): bir kademenin kaç XP tuttuğu,
//     kaç kademe olduğu, her kademedeki ücretsiz/premium softCurrency
//     ödülü, ve premium hattın hangi gerçek-para productId'siyle açıldığı.
//     Firestore yerine sabit Dart sabitleri, pack_catalog.dart ile aynı
//     gerekçe (sayıları gizleyecek bir sunucu yok, bu projenin Cloud
//     Functions'ı yok — bkz. functions/src/index.ts). Ödül miktarları
//     proje planına göre geliştiricinin yer tutucusudur, kullanıcı playtest'i
//     sonrası ince ayar yapılacak; bilerek HER İKİ hatta da (premium dahil)
//     sadece softCurrency — asla diamonds değil — bir pass ödülü bir client
//     yazmasıdır, ve firestore.rules'daki wallet kuralı bir client
//     yazmasının hangi hattan gelirse gelsin diamonds'ı asla artırmasına
//     izin vermez (o kuralın başlık yorumuna bakın), bu yüzden parayla
//     açılan bir premium kademe bile sadece client'ın zaten kendine
//     verebildiği para birimini dağıtabilir.
const seasonPassPremiumProductId = 'season_pass_premium';

/// EN: Faz 18, project owner spec: "pass ödüllerini de hem free hem premium
/// şimdilik hepsi ücretsiz olsun ki test edebileyim" — TEMPORARY testing
/// convenience that lets premium-tier rewards be claimed by everyone
/// without a real purchase. Deliberately does NOT touch [SeasonPass.
/// premiumUnlocked] or firestore.rules' matching field-lock (which still
/// forbids a client from ever flipping that field false→true) — instead
/// SeasonPassRepository._claimTierReward and SeasonPassScreen just skip
/// CHECKING that field while this is true, so the real protection stays
/// fully intact for when this flag is flipped back to false before
/// shipping.
/// TR: Faz 18, proje sahibi talimatı: "pass ödüllerini de hem free hem
/// premium şimdilik hepsi ücretsiz olsun ki test edebileyim" — premium
/// kademe ödüllerinin gerçek bir satın alma olmadan herkes tarafından
/// talep edilebilmesini sağlayan GEÇİCİ bir test kolaylığı. Bilerek
/// [SeasonPass.premiumUnlocked]'a ya da firestore.rules'ın eşleşen alan-
/// kilidine (bu hâlâ bir client'ın o alanı asla false'tan true'ya
/// çevirmesini yasaklıyor) dokunmaz — bunun yerine
/// SeasonPassRepository._claimTierReward ve SeasonPassScreen bu true iken
/// sadece o alanı KONTROL ETMEYİ atlar, böylece bu bayrak
/// gönderim öncesi tekrar false'a çevrildiğinde gerçek koruma tamamen
/// sağlam kalır.
const kSeasonPassPremiumFreeForTesting = true;

const xpPerTier = 100;
const maxSeasonPassTier = 20;

const _freeRewardBaseSoftCurrency = 40;
const _premiumRewardBaseSoftCurrency = 90;

/// EN: XP awarded per finished offline match (Faz 14) — same win/draw/loss
/// shape as ShopRepository's softCurrency match reward.
/// TR: Bitmiş her offline maç için verilen XP (Faz 14) — ShopRepository'nin
/// softCurrency maç ödülüyle aynı galibiyet/beraberlik/mağlubiyet şekli.
const seasonPassXpWin = 30;
const seasonPassXpDraw = 15;
const seasonPassXpLoss = 5;

/// EN: The highest tier [xp] has reached, clamped to [maxSeasonPassTier].
/// Tier 0 means no tier has been reached yet.
/// TR: [xp]'nin ulaştığı en yüksek kademe, [maxSeasonPassTier]'a
/// sınırlanmış. Kademe 0, henüz hiçbir kademeye ulaşılmadığı anlamına
/// gelir.
int tierAtXp(int xp) => (xp ~/ xpPerTier).clamp(0, maxSeasonPassTier);

int freeRewardSoftCurrency(int tier) => _freeRewardBaseSoftCurrency * tier;

int premiumRewardSoftCurrency(int tier) => _premiumRewardBaseSoftCurrency * tier;
