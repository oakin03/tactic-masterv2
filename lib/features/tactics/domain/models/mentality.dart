// EN: The team's overall attacking approach (Faz 17 user feedback: replace
//     the old "Oyun Stili" 5-icon single-select row with a named, explicit
//     mentality choice) — 5 values from most to least attacking. Feeds
//     MatchEngine.simulate's expected-goals and possession math (see that
//     file's header) alongside [TeamAggression]/[PressingIntensity]/
//     [PassingStyle], each persisted as its own field on [Lineup].
// TR: Takımın genel hücum yaklaşımı (Faz 17 kullanıcı geri bildirimi: eski
//     "Oyun Stili" 5-ikonlu tekli-seçim satırının yerine isimlendirilmiş,
//     açık bir mentalite seçimi) — en hücumcudan en defansife 5 değer.
//     MatchEngine.simulate'in beklenen gol ve topa sahip olma matematiğini
//     besler (o dosyanın başlığına bakın), [TeamAggression]/
//     [PressingIntensity]/[PassingStyle] ile birlikte, her biri [Lineup]
//     üzerinde kendi alanı olarak kalıcı hale getirilir.
enum Mentality {
  attacking('attacking'),
  balanced('balanced'),
  possession('possession'),
  counter('counter'),
  parkTheBus('park_the_bus');

  const Mentality(this.code);

  final String code;

  static Mentality fromCode(String code) {
    return Mentality.values.firstWhere(
      (mode) => mode.code == code,
      orElse: () => Mentality.balanced,
    );
  }
}
