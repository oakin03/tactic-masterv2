// EN: The 3 team-aggression (tackling hardness) options requested in Faz
//     10's user feedback, alongside the attack/press sliders in
//     TacticsSettings. The actual effect on fouls/cards/duels is a
//     match-engine concern (Faz 12 wires a placeholder formula) — this only
//     models the chosen preference, persisted with the tactics.
// TR: Faz 10'un kullanıcı geri bildiriminde istenen, TacticsSettings'teki
//     hücum/pres kaydırıcılarının yanındaki 3 takım sertliği (müdahale
//     sertliği) seçeneği. Faul/kart/ikili mücadelelere gerçek etkisi bir
//     maç motoru konusudur (Faz 12 bir yer tutucu formül bağlar) — bu sadece
//     seçilen tercihi modelleyip taktiklerle birlikte kalıcı hale getirir.
enum TeamAggression {
  gentle('gentle'),
  balanced('balanced'),
  hard('hard');

  const TeamAggression(this.code);

  final String code;

  static TeamAggression fromCode(String code) {
    return TeamAggression.values.firstWhere(
      (mode) => mode.code == code,
      orElse: () => TeamAggression.balanced,
    );
  }
}
