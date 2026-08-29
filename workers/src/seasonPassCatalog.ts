// EN: The one real-money product this Worker recognizes for the season
//     pass (Faz 14) — mirrors seasonPassPremiumProductId in the main app's
//     lib/features/season_pass/domain/season_pass_catalog.dart (kept in
//     sync by hand, same cross-language duplication tradeoff as
//     diamondCatalog.ts). Unlike DIAMOND_PACKS, this isn't consumed
//     repeatedly — buying it once sets seasonPass/current.premiumUnlocked
//     to true (see firestoreRest.ts's grantPremiumPassUnlock), which stays
//     true from then on.
// TR: Bu Worker'ın pass sistemi (Faz 14) için tanıdığı tek gerçek para
//     ürünü — ana uygulamanın lib/features/season_pass/domain/
//     season_pass_catalog.dart'ındaki seasonPassPremiumProductId'yi
//     yansıtır (elle senkron tutulur, diamondCatalog.ts ile aynı diller-
//     arası tekrar tavizi). DIAMOND_PACKS'ten farklı olarak bu tekrar
//     tekrar tüketilmez — bir kez satın almak seasonPass/current.
//     premiumUnlocked'ı true yapar (bkz. firestoreRest.ts'in
//     grantPremiumPassUnlock'ı), o andan sonra true kalır.
export const SEASON_PASS_PREMIUM_PRODUCT_ID = "season_pass_premium";
