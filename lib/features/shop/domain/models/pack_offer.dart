// EN: Immutable domain model mirroring a packsCatalog/{packId} document
//     (project doc section 9 — gacha player packs). Public catalog data
//     only (size, cost, which currency it's paid in, card image) — the
//     actual gacha odds live server-side only in packOdds and are never
//     sent to the client (see openPack.ts and firestore.rules).
// TR: Bir packsCatalog/{packId} dokümanını yansıtan immutable domain
//     modeli (proje dokümanı bölüm 9 — gacha oyuncu paketleri). Sadece
//     genel katalog verisi (adet, maliyet, hangi para biriminde ödendiği,
//     kart görseli) — gerçek gacha oranları sadece sunucu tarafında
//     packOdds'ta yaşar ve asla client'a gönderilmez (bkz. openPack.ts ve
//     firestore.rules).
enum PackCurrency { soft, diamonds }

class PackOffer {
  const PackOffer({
    required this.id,
    required this.size,
    required this.currency,
    required this.cost,
    required this.imagePath,
  });

  factory PackOffer.fromFirestore(String id, Map<String, dynamic> data) {
    return PackOffer(
      id: id,
      size: (data['size'] as num).toInt(),
      currency: data['currency'] == 'diamonds' ? PackCurrency.diamonds : PackCurrency.soft,
      cost: (data['cost'] as num).toInt(),
      imagePath: data['imagePath'] as String,
    );
  }

  final String id;
  final int size;
  final PackCurrency currency;
  final int cost;
  final String imagePath;
}
