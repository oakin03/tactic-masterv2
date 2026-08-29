// EN: Authoritative productId -> diamonds mapping (project doc section
//     12). This is the Worker's own copy, deliberately never trusting a
//     client-supplied amount — mirrors the `diamondPacks` list in the main
//     app's lib/features/shop/domain/pack_catalog.dart (kept in sync by
//     hand; the two can't share source since one is Dart and one is
//     TypeScript, same cross-language duplication tradeoff documented
//     elsewhere in this project for the same reason).
// TR: Yetkili productId -> diamonds eşlemesi (proje dokümanı bölüm 12).
//     Bu, Worker'ın kendi kopyasıdır, bilerek client'ın verdiği bir
//     miktara asla güvenmez — ana uygulamanın
//     lib/features/shop/domain/pack_catalog.dart'ındaki `diamondPacks`
//     listesini yansıtır (elle senkron tutulur; ikisi kaynak paylaşamaz
//     çünkü biri Dart biri TypeScript, bu projede aynı sebeple başka
//     yerlerde de belgelenen aynı diller-arası tekrar tavizidir).
export const DIAMOND_PACKS: Record<string, number> = {
  diamonds_small: 100,
  diamonds_medium: 550,
  diamonds_large: 1200,
};
