// EN: Immutable domain model mirroring clubs/{clubId}/seasonPass/current
//     (Faz 14, project doc's "pass sistemi" — never built in the original
//     0-9 phase plan). A single ever-running pass ([seasonId] is a static
//     placeholder constant for now — a real calendar-season rotation is
//     future work, not required by the project plan's Faz 14 scope) tracks
//     [xp] earned from playing matches, which tier that unlocks (see
//     season_pass_catalog.dart's tierAtXp), which free/premium tier
//     rewards have already been claimed (so a claim can't be repeated), and
//     whether the premium track is unlocked. [premiumUnlocked] is the one
//     field this model treats specially: like Wallet.diamonds, it can only
//     ever be set true by the Cloudflare Worker after a real-money purchase
//     (see firestore.rules' seasonPass rule and workers/src/index.ts) —
//     never by a client write.
// TR: clubs/{clubId}/seasonPass/current dokümanını yansıtan immutable
//     domain modeli (Faz 14, proje dokümanının "pass sistemi" — orijinal
//     0-9 faz planında hiç kurulmamıştı). Tek, sürekli çalışan bir pass
//     ([seasonId] şimdilik statik bir yer tutucu sabit — gerçek bir takvim
//     sezon rotasyonu ileriki bir iş, proje planının Faz 14 kapsamı
//     tarafından gerekli değil) oynanan maçlardan kazanılan [xp]'yi, bunun
//     hangi kademeyi açtığını (bkz. season_pass_catalog.dart'ın tierAtXp'i),
//     hangi ücretsiz/premium kademe ödüllerinin zaten talep edildiğini
//     (böylece bir talep tekrarlanamaz) ve premium hattın açık olup
//     olmadığını takip eder. [premiumUnlocked], bu modelin özel muamele
//     ettiği tek alan: Wallet.diamonds gibi, sadece gerçek bir satın
//     almadan sonra Cloudflare Worker tarafından true yapılabilir (bkz.
//     firestore.rules'ın seasonPass kuralı ve workers/src/index.ts) — asla
//     bir client yazmasıyla değil.
const currentSeasonPassId = 'season_1';

class SeasonPass {
  const SeasonPass({
    required this.seasonId,
    required this.xp,
    required this.premiumUnlocked,
    required this.claimedFreeTiers,
    required this.claimedPremiumTiers,
  });

  const SeasonPass.initial()
      : seasonId = currentSeasonPassId,
        xp = 0,
        premiumUnlocked = false,
        claimedFreeTiers = const {},
        claimedPremiumTiers = const {};

  factory SeasonPass.fromFirestore(Map<String, dynamic>? data) {
    if (data == null) return const SeasonPass.initial();
    return SeasonPass(
      seasonId: data['seasonId'] as String? ?? currentSeasonPassId,
      xp: (data['xp'] as num?)?.toInt() ?? 0,
      premiumUnlocked: data['premiumUnlocked'] as bool? ?? false,
      claimedFreeTiers: {
        for (final tier in (data['claimedFreeTiers'] as List<dynamic>? ?? const []))
          (tier as num).toInt(),
      },
      claimedPremiumTiers: {
        for (final tier in (data['claimedPremiumTiers'] as List<dynamic>? ?? const []))
          (tier as num).toInt(),
      },
    );
  }

  final String seasonId;
  final int xp;
  final bool premiumUnlocked;
  final Set<int> claimedFreeTiers;
  final Set<int> claimedPremiumTiers;

  Map<String, dynamic> toFirestoreMap() => {
        'seasonId': seasonId,
        'xp': xp,
        'premiumUnlocked': premiumUnlocked,
        'claimedFreeTiers': claimedFreeTiers.toList(),
        'claimedPremiumTiers': claimedPremiumTiers.toList(),
      };
}
