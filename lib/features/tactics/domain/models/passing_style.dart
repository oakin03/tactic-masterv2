// EN: The team's preferred passing distance/tempo (Faz 17 — new tactic
//     category requested alongside Mentality/Sertlik/Pres). Feeds
//     MatchEngine.simulate's possession/chance-quality math (see that file's
//     header): short favors keeping the ball, long favors fewer, higher-
//     variance chances.
// TR: Takımın tercih ettiği pas mesafesi/tempo (Faz 17 — Mentalite/Sertlik/
//     Pres'in yanında istenen yeni taktik kategorisi). MatchEngine.simulate'in
//     topa sahip olma/fırsat kalitesi matematiğini besler (o dosyanın
//     başlığına bakın): kısa pas topu elde tutmayı, uzun pas daha az ama daha
//     yüksek varyanslı fırsatları destekler.
enum PassingStyle {
  short('short'),
  medium('medium'),
  long('long');

  const PassingStyle(this.code);

  final String code;

  static PassingStyle fromCode(String code) {
    return PassingStyle.values.firstWhere(
      (mode) => mode.code == code,
      orElse: () => PassingStyle.medium,
    );
  }
}
