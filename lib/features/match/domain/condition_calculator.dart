// EN: Placeholder condition (fatigue) math for the live match's Kondisyon
//     tab (project doc section 3.2): condition drops as the match
//     progresses, more slowly for younger players and players with higher
//     stamina. Per the project plan, the developer owns designing these exact
//     numbers and will refine them after user playtesting — this doesn't
//     yet feed back into MatchEngine's goal-scoring math (that link is a
//     later-phase concern once the auto-substitution feature consumes it).
// TR: Canlı maç Kondisyon sekmesi için yer tutucu kondisyon (yorgunluk)
//     matematiği (proje dokümanı bölüm 3.2): kondisyon maç ilerledikçe
//     düşer, genç oyuncularda ve dayanıklılığı yüksek oyuncularda daha
//     yavaş düşer. Proje planına göre bu kesin sayıları tasarlamak
//     geliştiriciye ait ve kullanıcı playtest'i sonrası iyileştirilecek — bu
//     henüz MatchEngine'in gol atma matematiğine geri beslenmiyor (o bağlantı,
//     otomatik oyuncu değişikliği özelliği bunu kullanmaya başladığında
//     ele alınacak sonraki faz konusu).
const _minCondition = 20;
const _maxCondition = 100;
const _baseDecayPerMinute = 0.7;

/// EN: Returns the player's condition percentage (20-100) at [minute] of a
/// 90-minute match, given their [age] and [stamina] (0-100) attributes.
/// TR: [age] ve [stamina] (0-100) özellikleri verilen bir oyuncunun,
/// 90 dakikalık bir maçın [minute]'ındaki kondisyon yüzdesini (20-100)
/// döner.
int conditionAt({required int minute, required int age, required int stamina}) {
  final staminaFactor = (1 - (stamina - 50) / 100).clamp(0.5, 1.5);
  final ageFactor = (1 + (age - 24) / 60).clamp(0.7, 1.3);

  final decayPerMinute =
      (_baseDecayPerMinute * staminaFactor * ageFactor).clamp(0.3, 1.1);

  final condition = _maxCondition - decayPerMinute * minute;
  return condition.clamp(_minCondition.toDouble(), _maxCondition.toDouble()).round();
}
