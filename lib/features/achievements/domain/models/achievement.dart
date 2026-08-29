// EN: Static, immutable definition of a single achievement ("başarı") — a
//     category it tracks progress in (see [AchievementCategory]), the
//     cumulative threshold of that category's counter it requires (see
//     AchievementProgress.valueFor), and the diamond reward it pays out once
//     claimed. Achievements themselves are never written to Firestore (same
//     reasoning as season_pass_catalog.dart/pack_catalog.dart: no server to
//     keep numbers secret from, this project has no Cloud Functions) — only
//     which ones a club has already claimed is persisted, in
//     AchievementProgress.claimedAchievementIds.
// TR: Tek bir başarının statik, immutable tanımı: ilerlemesini takip ettiği
//     bir kategori (bkz. [AchievementCategory]), o kategorinin sayacının
//     gerektirdiği kümülatif eşik (bkz. AchievementProgress.valueFor) ve
//     talep edildiğinde ödediği elmas ödülü. Başarıların kendisi asla
//     Firestore'a yazılmaz (season_pass_catalog.dart/pack_catalog.dart ile
//     aynı gerekçe: sayıları gizleyecek bir sunucu yok, bu projenin Cloud
//     Functions'ı yok) — sadece bir kulübün hangilerini zaten talep ettiği
//     kalıcı hale getirilir, AchievementProgress.claimedAchievementIds'te.

/// EN: Which cumulative counter an achievement tracks — each maps 1:1 to a
/// field on AchievementProgress (see that model's header for why the two
/// stay in lockstep).
/// TR: Bir başarının hangi kümülatif sayacı takip ettiği — her biri
/// AchievementProgress üzerindeki bir alana 1:1 eşlenir (ikisinin neden
/// birlikte hareket ettiği için o modelin başlığına bakın).
enum AchievementCategory {
  goals('goals'),
  wins('wins'),
  appearances('appearances'),
  cleanSheets('clean_sheets'),
  discipline('discipline');

  const AchievementCategory(this.code);

  final String code;

  static AchievementCategory fromCode(String code) {
    return AchievementCategory.values.firstWhere(
      (category) => category.code == code,
      orElse: () => throw ArgumentError('Unknown AchievementCategory code: $code'),
    );
  }
}

class Achievement {
  const Achievement({
    required this.id,
    required this.category,
    required this.target,
    required this.diamondReward,
  });

  /// EN: Stable identifier persisted inside AchievementProgress.
  ///     claimedAchievementIds — never change an existing id once shipped,
  ///     or an already-claimed achievement would silently become
  ///     re-claimable (same "id is forever" rule as FacilityType.code).
  /// TR: AchievementProgress.claimedAchievementIds içinde kalıcı hale
  ///     getirilen sabit tanımlayıcı — bir kez yayınlandıktan sonra mevcut
  ///     bir id'yi asla değiştirmeyin, yoksa zaten talep edilmiş bir başarı
  ///     sessizce yeniden talep edilebilir hale gelir (FacilityType.code ile
  ///     aynı "id sonsuza dek kalıcıdır" kuralı).
  final String id;

  final AchievementCategory category;

  /// EN: The cumulative counter value (see AchievementProgress.valueFor)
  /// that must be reached before this achievement can be claimed.
  /// TR: Bu başarının talep edilebilmesi için ulaşılması gereken kümülatif
  /// sayaç değeri (bkz. AchievementProgress.valueFor).
  final int target;

  final int diamondReward;
}
