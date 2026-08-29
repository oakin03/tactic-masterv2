// EN: Immutable domain model mirroring clubs/{clubId}/wallet/current
//     (project doc section 10 — club economy currency). Two balances:
//     diamonds (premium, IAP-only) and softCurrency (earned from playing,
//     see functions/src/match/grantOfflineMatchReward.ts). Hand-written
//     rather than freezed for the same toolchain-version reason as every
//     other model in this project (see player.dart's header comment).
// TR: clubs/{clubId}/wallet/current dokümanını yansıtan immutable domain
//     modeli (proje dokümanı bölüm 10 — kulüp ekonomisi para birimi). İki
//     bakiye: diamonds (premium, sadece IAP) ve softCurrency (oynayarak
//     kazanılır, bkz. functions/src/match/grantOfflineMatchReward.ts).
//     Bu projedeki diğer tüm modellerle aynı araç zinciri sürüm nedeniyle
//     freezed yerine elle yazılmıştır (bkz. player.dart'ın başlık yorumu).
class Wallet {
  const Wallet({required this.diamonds, required this.softCurrency});

  const Wallet.zero() : diamonds = 0, softCurrency = 0;

  factory Wallet.fromFirestore(Map<String, dynamic>? data) {
    if (data == null) return const Wallet.zero();
    return Wallet(
      diamonds: (data['diamonds'] as num?)?.toInt() ?? 0,
      softCurrency: (data['softCurrency'] as num?)?.toInt() ?? 0,
    );
  }

  final int diamonds;
  final int softCurrency;
}
