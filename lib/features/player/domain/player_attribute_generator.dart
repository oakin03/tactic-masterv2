// EN: Generates a position-appropriate [PlayerAttributes] bundle around a
//     player's existing [overallRating] (Faz 18, project owner spec:
//     "oyuncu üretilirken mevkiisine uygun özellikleri daha iyi diğer
//     özellikleri daha kötü olacak şekilde üretilmeli"). Deliberately keeps
//     [overallRating] as the authoritative single number every existing
//     system (formations, bench sorting, MatchEngine's strength average,
//     UI rating badges) already depends on — rather than re-deriving it
//     from attributes and risking a rebalance of every league/pack tuning
//     number in this project, attributes are generated to CORRELATE with
//     the already-rolled rating: primary attributes for the position roll
//     above it, secondary ones roll below it. The developer's placeholder offsets/
//     spreads per the project plan, to be tuned after user playtesting like
//     every other formula in this codebase.
// TR: Bir oyuncunun zaten var olan [overallRating]'i etrafında, mevkiye
//     uygun bir [PlayerAttributes] paketi üretir (Faz 18, proje sahibi
//     talimatı: "oyuncu üretilirken mevkiisine uygun özellikleri daha iyi
//     diğer özellikleri daha kötü olacak şekilde üretilmeli"). Bilerek
//     [overallRating]'i, mevcut her sistemin (formasyonlar, yedek
//     sıralaması, MatchEngine'in güç ortalaması, UI rating rozetleri) zaten
//     bağımlı olduğu tek otoriter sayı olarak korur — onu özelliklerden
//     yeniden türetip bu projedeki her lig/paket ayar sayısını yeniden
//     dengeleme riski almak yerine, özellikler zaten atılmış olan ratingle
//     KORELE olacak şekilde üretilir: mevki için birincil özellikler
//     ratingin üstüne, ikincil olanlar altına yuvarlanır. Bu koddaki her
//     diğer formül gibi, proje planına göre geliştiricinin yer tutucu
//     ofsetleri/yayılımları, kullanıcı playtest'i sonrası ince ayar
//     yapılacak.
import 'dart:math';

import 'models/player_attributes.dart';
import 'models/player_position.dart';

PlayerAttributes generateAttributes({
  required PlayerPosition position,
  required int overallRating,
  required Random random,
}) {
  int roll(int center, {int spread = 10}) =>
      (center + random.nextInt(spread * 2 + 1) - spread).clamp(1, 99);

  if (position == PlayerPosition.goalkeeper) {
    return PlayerAttributes(
      reflexes: roll(overallRating + 6),
      positioning: roll(overallRating + 4),
      saving: roll(overallRating + 6),
      jumping: roll(overallRating + 2),
      oneOnOnes: roll(overallRating + 3),
      longPassing: roll(overallRating - 10),
      passing: roll(overallRating - 14),
      stamina: roll(65, spread: 15),
      injuryRisk: roll(25, spread: 15).clamp(5, 60),
      heightCm: 180 + random.nextInt(16),
      // EN/TR: Unused by a goalkeeper — low, neutral placeholders only.
      pace: roll(40, spread: 12),
      shotPower: roll(30, spread: 10),
      strength: roll(overallRating - 5),
      heading: roll(40, spread: 12),
      defending: roll(30, spread: 10),
      dribbling: roll(30, spread: 10),
      workRate: roll(overallRating - 5),
      aggression: roll(40, spread: 15),
    );
  }

  final profile = _outfieldProfiles[position]!;
  return PlayerAttributes(
    pace: roll(overallRating + profile.pace),
    shotPower: roll(overallRating + profile.shotPower),
    strength: roll(overallRating + profile.strength),
    heading: roll(overallRating + profile.heading),
    defending: roll(overallRating + profile.defending),
    dribbling: roll(overallRating + profile.dribbling),
    passing: roll(overallRating + profile.passing),
    workRate: roll(overallRating + profile.workRate),
    aggression: roll(50 + profile.aggression, spread: 15),
    stamina: roll(70 + profile.stamina, spread: 12),
    injuryRisk: roll(35 - profile.durability, spread: 15).clamp(5, 80),
    heightCm: profile.minHeightCm + random.nextInt(profile.heightRangeCm),
    // EN/TR: Unused by an outfield player — low, neutral placeholders only.
    reflexes: roll(20, spread: 10),
    positioning: roll(overallRating - 20),
    saving: roll(15, spread: 10),
    jumping: roll(overallRating + profile.heading ~/ 2),
    oneOnOnes: roll(20, spread: 10),
    longPassing: roll(overallRating + profile.passing - 5),
  );
}

class _OutfieldProfile {
  const _OutfieldProfile({
    this.pace = 0,
    this.shotPower = 0,
    this.strength = 0,
    this.heading = 0,
    this.defending = 0,
    this.dribbling = 0,
    this.passing = 0,
    this.workRate = 0,
    this.aggression = 0,
    this.stamina = 0,
    this.durability = 0,
    required this.minHeightCm,
    required this.heightRangeCm,
  });

  /// EN: Every field below is an OFFSET from [overallRating] (or, for
  /// aggression/stamina/durability, from a fixed neutral baseline) — not an
  /// absolute value.
  /// TR: Aşağıdaki her alan [overallRating]'den (aggression/stamina/
  /// durability için sabit bir nötr taban değerden) bir OFSET'tir — mutlak
  /// bir değer değil.
  final int pace;
  final int shotPower;
  final int strength;
  final int heading;
  final int defending;
  final int dribbling;
  final int passing;
  final int workRate;
  final int aggression;
  final int stamina;

  /// EN: Higher durability lowers the rolled injuryRisk.
  /// TR: Daha yüksek dayanıklılık, yuvarlanan injuryRisk'i düşürür.
  final int durability;
  final int minHeightCm;
  final int heightRangeCm;
}

const _outfieldProfiles = <PlayerPosition, _OutfieldProfile>{
  PlayerPosition.centerBack: _OutfieldProfile(
    defending: 14,
    strength: 10,
    heading: 10,
    pace: -8,
    dribbling: -12,
    shotPower: -14,
    passing: -4,
    workRate: 2,
    aggression: 10,
    durability: 5,
    minHeightCm: 183,
    heightRangeCm: 14,
  ),
  PlayerPosition.leftBack: _OutfieldProfile(
    defending: 8,
    pace: 8,
    dribbling: 0,
    shotPower: -14,
    heading: -6,
    passing: 2,
    workRate: 10,
    aggression: 4,
    stamina: 5,
    minHeightCm: 172,
    heightRangeCm: 14,
  ),
  PlayerPosition.rightBack: _OutfieldProfile(
    defending: 8,
    pace: 8,
    dribbling: 0,
    shotPower: -14,
    heading: -6,
    passing: 2,
    workRate: 10,
    aggression: 4,
    stamina: 5,
    minHeightCm: 172,
    heightRangeCm: 14,
  ),
  PlayerPosition.defensiveMidfielder: _OutfieldProfile(
    defending: 10,
    passing: 8,
    strength: 6,
    workRate: 8,
    pace: -4,
    dribbling: -2,
    shotPower: -8,
    aggression: 8,
    durability: 2,
    minHeightCm: 176,
    heightRangeCm: 14,
  ),
  PlayerPosition.centralMidfielder: _OutfieldProfile(
    passing: 12,
    workRate: 8,
    dribbling: 4,
    defending: -2,
    shotPower: -4,
    stamina: 8,
    minHeightCm: 172,
    heightRangeCm: 15,
  ),
  PlayerPosition.attackingMidfielder: _OutfieldProfile(
    passing: 12,
    dribbling: 10,
    shotPower: 4,
    pace: 4,
    defending: -14,
    workRate: -2,
    minHeightCm: 170,
    heightRangeCm: 14,
  ),
  PlayerPosition.leftMidfielder: _OutfieldProfile(
    pace: 8,
    dribbling: 8,
    passing: 6,
    defending: -8,
    workRate: 6,
    stamina: 6,
    minHeightCm: 170,
    heightRangeCm: 13,
  ),
  PlayerPosition.rightMidfielder: _OutfieldProfile(
    pace: 8,
    dribbling: 8,
    passing: 6,
    defending: -8,
    workRate: 6,
    stamina: 6,
    minHeightCm: 170,
    heightRangeCm: 13,
  ),
  PlayerPosition.leftWinger: _OutfieldProfile(
    pace: 14,
    dribbling: 14,
    shotPower: 4,
    defending: -16,
    passing: 2,
    minHeightCm: 168,
    heightRangeCm: 14,
  ),
  PlayerPosition.rightWinger: _OutfieldProfile(
    pace: 14,
    dribbling: 14,
    shotPower: 4,
    defending: -16,
    passing: 2,
    minHeightCm: 168,
    heightRangeCm: 14,
  ),
  PlayerPosition.striker: _OutfieldProfile(
    shotPower: 14,
    heading: 10,
    pace: 6,
    dribbling: 4,
    defending: -18,
    strength: 4,
    passing: -6,
    minHeightCm: 176,
    heightRangeCm: 16,
  ),
};
