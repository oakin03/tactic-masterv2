// EN: Player growth/experience system (Faz 18, project owner spec: "maç
//     oynadıkça oyuncular biraz gelişmeli nadiren, oyuncuların xp barı
//     olacak hem maç hem antrenmanla xp kazanacak" — fixes the reported bug
//     that a freshly-generated Bronze player's rating never moved for the
//     rest of the game). [applyXp] is a pure function: accumulate the gained
//     xp, and for every full [xpPerGrowthCheck] threshold crossed, roll a
//     [growthChance] probability to bump [Player.overallRating] by 1 (never
//     past [Player.potential] — a player who has already maxed out their
//     potential keeps earning xp for the profile screen's bar, but can never
//     grow further) plus nudge one of their position-relevant attributes up
//     by 1 (see player_attribute_generator.dart's per-position profiles for
//     which attributes matter for which position) so the attribute bundle
//     stays roughly consistent with the new rating. Deliberately probabilistic
//     rather than a guaranteed +1 per threshold — "nadiren" (rarely) was the
//     explicit project owner requirement, so most matches/sessions leave a
//     player unchanged even once they've banked enough xp.
// TR: Oyuncu gelişim/deneyim sistemi (Faz 18, proje sahibi talimatı: "maç
//     oynadıkça oyuncular biraz gelişmeli nadiren, oyuncuların xp barı
//     olacak hem maç hem antrenmanla xp kazanacak" — yeni üretilmiş bir
//     Bronz oyuncusunun ratinginin oyunun geri kalanında hiç değişmemesi
//     bildirilen hatasını düzeltir). [applyXp] saf bir fonksiyondur: kazanılan
//     xp'yi biriktirir, ve geçilen her tam [xpPerGrowthCheck] eşiği için,
//     [Player.overallRating]'i 1 artırma ([Player.potential]'ı asla geçmeden
//     — potansiyelini zaten doldurmuş bir oyuncu profil ekranının barı için
//     xp kazanmaya devam eder ama artık büyüyemez) artı mevkiyle alakalı bir
//     özelliğini 1 artırma (hangi özelliklerin hangi mevki için önemli
//     olduğu için player_attribute_generator.dart'ın mevki-başına
//     profillerine bakın) [growthChance] olasılığını dener, böylece özellik
//     paketi yeni ratingle kabaca tutarlı kalır. Her eşik için garanti +1
//     yerine bilerek olasılıksal — "nadiren" proje sahibinin açık talebiydi,
//     bu yüzden çoğu maç/antrenman, yeterli xp birikmiş olsa bile bir
//     oyuncuyu değişmeden bırakır.
import 'dart:math';

import 'models/player.dart';
import 'models/player_attributes.dart';
import 'models/player_position.dart';

const xpPerGrowthCheck = 100;
const growthChance = 0.35;

const matchAppearanceXp = 5;
const matchWinBonusXp = 3;

class PlayerGrowthResult {
  const PlayerGrowthResult({required this.player, required this.improved});

  final Player player;

  /// EN: True if [overallRating] actually increased (useful for a "gelişti!"
  /// toast/badge on the profile screen).
  /// TR: [overallRating] gerçekten arttıysa true (profil ekranında bir
  /// "gelişti!" bildirimi/rozeti için kullanışlı).
  final bool improved;
}

/// EN: Which of a position's attributes are eligible to be nudged up on
/// growth — mirrors player_attribute_generator.dart's primary attributes
/// per position category, kept as a small separate table here rather than
/// importing the generator's private profiles (growth only needs the
/// attribute NAMES to bump, not the full generation profile).
/// TR: Gelişimde hangi özelliğin yukarı itilmeye uygun olduğu — mevki
/// kategorisi başına player_attribute_generator.dart'ın birincil
/// özellikleriyle örtüşür, üretecinin private profillerini import etmek
/// yerine burada küçük, ayrı bir tablo olarak tutulur (gelişim sadece
/// artırılacak özellik İSİMLERİNE ihtiyaç duyar, tam üretim profiline
/// değil).
PlayerGrowthResult applyXp(Player player, int xpGained, Random random) {
  var xp = player.xp + xpGained;
  var rating = player.overallRating;
  var attributes = player.attributes;
  var improved = false;

  while (xp >= xpPerGrowthCheck) {
    xp -= xpPerGrowthCheck;
    if (rating < player.potential && random.nextDouble() < growthChance) {
      rating += 1;
      attributes = _bumpAttribute(attributes, player.position, random);
      improved = true;
    }
  }

  return PlayerGrowthResult(
    player: player.copyWith(xp: xp, overallRating: rating, attributes: attributes),
    improved: improved,
  );
}

PlayerAttributes _bumpAttribute(PlayerAttributes attributes, PlayerPosition position, Random random) {
  final candidates = position == PlayerPosition.goalkeeper
      ? const ['reflexes', 'positioning', 'saving', 'oneOnOnes']
      : switch (position.category) {
          PositionCategory.defender => const ['defending', 'strength', 'heading'],
          PositionCategory.midfielder => const ['passing', 'dribbling', 'workRate'],
          PositionCategory.forward => const ['shotPower', 'pace', 'dribbling'],
          PositionCategory.goalkeeper => const ['reflexes', 'positioning', 'saving'],
        };
  final attribute = candidates[random.nextInt(candidates.length)];
  return switch (attribute) {
    'reflexes' => attributes.copyWith(reflexes: (attributes.reflexes + 1).clamp(1, 99)),
    'positioning' => attributes.copyWith(positioning: (attributes.positioning + 1).clamp(1, 99)),
    'saving' => attributes.copyWith(saving: (attributes.saving + 1).clamp(1, 99)),
    'oneOnOnes' => attributes.copyWith(oneOnOnes: (attributes.oneOnOnes + 1).clamp(1, 99)),
    'defending' => attributes.copyWith(defending: (attributes.defending + 1).clamp(1, 99)),
    'strength' => attributes.copyWith(strength: (attributes.strength + 1).clamp(1, 99)),
    'heading' => attributes.copyWith(heading: (attributes.heading + 1).clamp(1, 99)),
    'passing' => attributes.copyWith(passing: (attributes.passing + 1).clamp(1, 99)),
    'dribbling' => attributes.copyWith(dribbling: (attributes.dribbling + 1).clamp(1, 99)),
    'workRate' => attributes.copyWith(workRate: (attributes.workRate + 1).clamp(1, 99)),
    'shotPower' => attributes.copyWith(shotPower: (attributes.shotPower + 1).clamp(1, 99)),
    'pace' => attributes.copyWith(pace: (attributes.pace + 1).clamp(1, 99)),
    _ => attributes,
  };
}
