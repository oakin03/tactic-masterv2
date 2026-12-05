// EN: Static pack/odds catalog (project doc section 9 — gacha player
//     packs). Hardcoded Dart constants rather than a Firestore collection:
//     since this project has no Cloud Functions (see functions/src/
//     index.ts's header comment — Blaze isn't available), pack opening
//     runs entirely client-side (see PackOpeningService), so there is no
//     server to keep these odds secret from anyway — a decompiled client
//     could read them either way. This matches how other static game
//     config already lives as Dart constants in this project (e.g.
//     _strengthRangeByLeagueType in league_season_service.dart,
//     _starterSquadComposition in squad_repository.dart). The exact
//     costs/odds are the developer's placeholder per the project plan — tune
//     after playtesting.
// TR: Statik paket/oran kataloğu (proje dokümanı bölüm 9 — gacha oyuncu
//     paketleri). Bir Firestore koleksiyonu yerine sabit Dart sabitleri:
//     bu projenin Cloud Functions'ı olmadığından (bkz. functions/src/
//     index.ts'in başlık yorumu — Blaze kullanılamıyor), paket açma
//     tamamen client-side çalışır (bkz. PackOpeningService), bu yüzden bu
//     oranları client'tan gizleyecek bir sunucu zaten yok — decompile
//     edilmiş bir client bunları her halükarda okuyabilir. Bu, bu
//     projedeki diğer statik oyun ayarlarının zaten Dart sabiti olarak
//     yaşamasıyla tutarlı (örn. league_season_service.dart'taki
//     _strengthRangeByLeagueType, squad_repository.dart'taki
//     _starterSquadComposition). Kesin maliyetler/oranlar proje planına
//     göre geliştiricinin yer tutucusudur — playtest sonrası ince ayar
//     yapılacak.
import '../../club/domain/models/league_type.dart';
import 'models/pack_offer.dart';

const packsCatalog = <PackOffer>[
  PackOffer(id: 'pack_1', size: 1, currency: PackCurrency.soft, cost: 150, imagePath: 'assets/images/packs/pack_1_placeholder.png'),
  PackOffer(id: 'pack_2', size: 2, currency: PackCurrency.diamonds, cost: 80, imagePath: 'assets/images/packs/pack_2_placeholder.png'),
  PackOffer(id: 'pack_3', size: 3, currency: PackCurrency.diamonds, cost: 180, imagePath: 'assets/images/packs/pack_3_placeholder.png'),
];

class RarityTier {
  const RarityTier({
    required this.weight,
    required this.minOverall,
    required this.maxOverall,
  });

  final int weight;
  final int minOverall;
  final int maxOverall;
}

const packOddsByLeague = <LeagueType, List<RarityTier>>{
  LeagueType.bronze: [
    RarityTier(weight: 70, minOverall: 55, maxOverall: 68),
    RarityTier(weight: 25, minOverall: 69, maxOverall: 78),
    RarityTier(weight: 5, minOverall: 79, maxOverall: 88),
  ],
  LeagueType.silver: [
    RarityTier(weight: 60, minOverall: 62, maxOverall: 74),
    RarityTier(weight: 30, minOverall: 75, maxOverall: 84),
    RarityTier(weight: 10, minOverall: 85, maxOverall: 92),
  ],
  LeagueType.gold: [
    RarityTier(weight: 50, minOverall: 68, maxOverall: 80),
    RarityTier(weight: 35, minOverall: 81, maxOverall: 88),
    RarityTier(weight: 15, minOverall: 89, maxOverall: 94),
  ],
  LeagueType.platinum: [
    RarityTier(weight: 40, minOverall: 74, maxOverall: 85),
    RarityTier(weight: 40, minOverall: 86, maxOverall: 91),
    RarityTier(weight: 20, minOverall: 92, maxOverall: 97),
  ],
};

/// EN: Real-money diamond top-up bundles (project doc section 12). The
/// Cloudflare Worker (see workers/src/index.ts) keeps its own authoritative
/// copy of `diamonds`-per-`productId` — it never trusts a client-supplied
/// amount — so this list existing here too is purely for the client to
/// know which Play Console productIds to query via `in_app_purchase`.
/// TR: Gerçek parayla elmas yükleme paketleri (proje dokümanı bölüm 12).
/// Cloudflare Worker (bkz. workers/src/index.ts) `productId` başına
/// `diamonds` miktarının kendi yetkili kopyasını tutar — client'ın verdiği
/// bir miktara asla güvenmez — bu yüzden bu listenin burada da bulunması
/// sadece client'ın `in_app_purchase` ile hangi Play Console
/// productId'lerini sorgulayacağını bilmesi içindir.
class DiamondPack {
  const DiamondPack({required this.productId, required this.diamonds});

  final String productId;
  final int diamonds;
}

const diamondPacks = <DiamondPack>[
  DiamondPack(productId: 'diamonds_small', diamonds: 100),
  DiamondPack(productId: 'diamonds_medium', diamonds: 550),
  DiamondPack(productId: 'diamonds_large', diamonds: 1200),
];
