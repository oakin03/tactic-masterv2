// EN: Static catalog of upgradeable club facilities (Faz 13; Faz 18
//     redesign per project owner spec: "tesis geliştirme ekranı yapacaksın
//     gerekli tesisleri koyacaksın antrenman sahası, stadyum, taraftarlar
//     için eğlence alanı, stadyum çimi vb geliştirmeler ekleyeceksin...
//     benzer oyunları incele" — researched against typical football-
//     manager mobile games (Top Eleven/Dream League-style facility sets)
//     and landed on 6 facilities: the 4 already here plus [pitchQuality]
//     and [fanZone]). Each facility starts at level 1 and can be upgraded
//     up to [maxFacilityLevel]; [currency]/[baseCost] decide what a
//     level-N→N+1 upgrade costs (see ClubFacilities.costToUpgrade).
//     Upgrades are now TIME-BASED (see [upgradeDuration]) rather than
//     instant, rushable with diamonds (lib/core/time_rush.dart) or —
//     placeholder for now — a "watch an ad" button that just finishes
//     immediately (kAdsEnabled). Every facility now has a REAL, wired
//     gameplay effect (see each type's own doc comment) — Faz 13 explicitly
//     left this unconnected; Faz 18 connects it.
// TR: Yükseltilebilir kulüp tesislerinin statik kataloğu (Faz 13; Faz 18
//     yeniden tasarımı, proje sahibi talimatına göre: "tesis geliştirme
//     ekranı yapacaksın gerekli tesisleri koyacaksın antrenman sahası,
//     stadyum, taraftarlar için eğlence alanı, stadyum çimi vb
//     geliştirmeler ekleyeceksin... benzer oyunları incele" — tipik futbol
//     menajerlik mobil oyunlarına (Top Eleven/Dream League tarzı tesis
//     setleri) göre araştırıldı ve 6 tesise karar verildi: buradaki mevcut
//     4'ü artı [pitchQuality] ve [fanZone]). Her tesis 1. seviyede başlar
//     ve [maxFacilityLevel]'e kadar yükseltilebilir; [currency]/[baseCost],
//     bir N→N+1 seviye yükseltmesinin maliyetine karar verir (bkz.
//     ClubFacilities.costToUpgrade). Yükseltmeler artık ANLIK değil,
//     GERÇEK ZAMANA DAYALI (bkz. [upgradeDuration]) — elmasla
//     (lib/core/time_rush.dart) ya da — şimdilik yer tutucu — anında
//     bitiren bir "reklam izle" butonuyla hızlandırılabilir (kAdsEnabled).
//     Her tesisin artık GERÇEK, bağlanmış bir oyun etkisi var (her tipin
//     kendi doc yorumuna bakın) — Faz 13 bunu bilerek bağlamamıştı; Faz 18
//     bağlıyor.
const maxFacilityLevel = 5;

enum FacilityCurrency { soft, diamonds }

enum FacilityType {
  /// EN: Unlocks/speeds up training slots (see lib/features/training) and
  /// raises the xp reward of every training session.
  /// TR: Antrenman kutucuklarını açar/hızlandırır (bkz.
  /// lib/features/training) ve her antrenman seansının xp ödülünü artırır.
  trainingGround('training_ground', FacilityCurrency.soft, 200),

  /// EN: Raises the xp reward of every training session (faster recovery
  /// means more effective sessions) alongside [trainingGround].
  /// TR: [trainingGround] ile birlikte her antrenman seansının xp ödülünü
  /// artırır (daha hızlı toparlanma, daha etkili seanslar demek).
  medicalCenter('medical_center', FacilityCurrency.soft, 250),

  /// EN: A better-maintained pitch reduces the away side's usual edge and
  /// adds to the club's home-advantage bonus in MatchEngine.simulate.
  /// TR: Daha iyi bakılan bir saha, deplasman tarafının olağan avantajını
  /// azaltır ve MatchEngine.simulate'teki ev sahibi avantajı bonusuna
  /// eklenir.
  pitchQuality('pitch_quality', FacilityCurrency.soft, 220),

  /// EN: A livelier crowd raises the season pass xp earned per match
  /// (seasonPassXpWin/Draw/Loss).
  /// TR: Daha canlı bir taraftar kitlesi, maç başına kazanılan pass
  /// sistemi xp'sini artırır (seasonPassXpWin/Draw/Loss).
  fanZone('fan_zone', FacilityCurrency.soft, 260),

  /// EN: Raises the potential ceiling of newly generated players (packs).
  /// TR: Yeni üretilen oyuncuların (paketler) potansiyel tavanını artırır.
  youthAcademy('youth_academy', FacilityCurrency.diamonds, 25),

  /// EN: Raises soft-currency revenue earned per match.
  /// TR: Maç başına kazanılan kulüp parası gelirini artırır.
  stadium('stadium', FacilityCurrency.diamonds, 35);

  const FacilityType(this.code, this.currency, this.baseCost);

  final String code;
  final FacilityCurrency currency;

  /// EN: Cost of the level 1→2 upgrade; each further level multiplies this
  /// by the level being left (see ClubFacilities.costToUpgrade) so later
  /// levels cost progressively more, same shape as most idle/manager games.
  /// TR: Seviye 1→2 yükseltmesinin maliyeti; her sonraki seviye bunu terk
  /// edilen seviyeyle çarpar (bkz. ClubFacilities.costToUpgrade), böylece
  /// sonraki seviyeler giderek daha pahalıya mal olur, çoğu idle/menajerlik
  /// oyunuyla aynı şekil.
  final int baseCost;

  static FacilityType fromCode(String code) {
    return FacilityType.values.firstWhere(
      (type) => type.code == code,
      orElse: () => throw ArgumentError('Unknown FacilityType code: $code'),
    );
  }

  /// EN: How long an upgrade FROM [currentLevel] takes — scales with the
  /// level being left, same progressive shape as [baseCost].
  /// TR: [currentLevel]'DEN yapılan bir yükseltmenin ne kadar sürdüğü —
  /// terk edilen seviyeyle ölçeklenir, [baseCost] ile aynı ilerleyen şekil.
  Duration upgradeDuration(int currentLevel) => Duration(minutes: 15 * currentLevel);
}
