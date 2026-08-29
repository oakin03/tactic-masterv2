// EN: The 12 standard outfield/goalkeeper positions used across the tactics
//     screen, formations and squad generation. Each carries a short on-pitch
//     label (shown on the player card position tag) and a broad category
//     used for grouping (e.g. squad seeding, formation slot validation).
// TR: Taktik ekranı, formasyonlar ve kadro üretiminde kullanılan 12 standart
//     saha/kaleci mevkisi. Her biri saha üzerinde gösterilecek kısa bir
//     etiket (oyuncu kartındaki mevki etiketi) ve gruplama için kullanılan
//     geniş bir kategori (örn. kadro üretimi, formasyon slotu doğrulama)
//     taşır.
enum PositionCategory { goalkeeper, defender, midfielder, forward }

enum PlayerPosition {
  goalkeeper('GK', PositionCategory.goalkeeper),
  centerBack('CB', PositionCategory.defender),
  leftBack('LB', PositionCategory.defender),
  rightBack('RB', PositionCategory.defender),
  defensiveMidfielder('CDM', PositionCategory.midfielder),
  centralMidfielder('CM', PositionCategory.midfielder),
  attackingMidfielder('CAM', PositionCategory.midfielder),
  leftMidfielder('LM', PositionCategory.midfielder),
  rightMidfielder('RM', PositionCategory.midfielder),
  leftWinger('LW', PositionCategory.forward),
  rightWinger('RW', PositionCategory.forward),
  striker('ST', PositionCategory.forward);

  const PlayerPosition(this.code, this.category);

  /// EN: Short code persisted to Firestore and shown on the player card.
  /// TR: Firestore'a kaydedilen ve oyuncu kartında gösterilen kısa kod.
  final String code;
  final PositionCategory category;

  static PlayerPosition fromCode(String code) {
    return PlayerPosition.values.firstWhere(
      (position) => position.code == code,
      orElse: () =>
          throw ArgumentError('Unknown PlayerPosition code: $code'),
    );
  }
}
