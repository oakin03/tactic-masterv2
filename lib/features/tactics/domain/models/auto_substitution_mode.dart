// EN: The 3 automatic substitution timing options from project doc section
//     2.4. The actual substitution algorithm (who gets subbed in/out) is a
//     match-engine concern for a later phase — this only models the user's
//     chosen timing preference, persisted with the tactics.
// TR: Proje dokümanı bölüm 2.4'teki 3 otomatik oyuncu değişikliği zamanlama
//     seçeneği. Gerçek değişiklik algoritması (kimin girip kimin çıkacağı)
//     sonraki bir fazdaki maç motorunun konusu — bu sadece kullanıcının
//     seçtiği zamanlama tercihini modelleyip taktiklerle birlikte kalıcı
//     hale getirir.
enum AutoSubstitutionMode {
  early('early'),
  late('late'),
  none('none');

  const AutoSubstitutionMode(this.code);

  final String code;

  static AutoSubstitutionMode fromCode(String code) {
    return AutoSubstitutionMode.values.firstWhere(
      (mode) => mode.code == code,
      orElse: () => AutoSubstitutionMode.none,
    );
  }
}
