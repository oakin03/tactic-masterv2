// EN: How high up the pitch the team presses (Faz 17 — replaced the old
//     0-100 [Lineup.pressLevel] slider with a named 3-option choice, matching
//     the discrete-menu pattern the project owner asked for). Feeds
//     MatchEngine.simulate's possession/shots math (see that file's header).
// TR: Takımın sahanın ne kadar yukarısında pres yaptığı (Faz 17 — eski 0-100
//     [Lineup.pressLevel] kaydırıcısının yerine, proje sahibinin istediği
//     ayrık-menü desenine uygun, isimlendirilmiş 3 seçenekli bir tercih).
//     MatchEngine.simulate'in topa sahip olma/şut matematiğini besler (o
//     dosyanın başlığına bakın).
enum PressingIntensity {
  low('low'),
  medium('medium'),
  high('high');

  const PressingIntensity(this.code);

  final String code;

  static PressingIntensity fromCode(String code) {
    return PressingIntensity.values.firstWhere(
      (mode) => mode.code == code,
      orElse: () => PressingIntensity.medium,
    );
  }
}
