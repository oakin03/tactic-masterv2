// EN: Shared color constants for the app. [homeTeam]/[awayTeam]/[conditionHigh]/
//     [conditionMedium]/[conditionLow]/[warning] are FUNCTIONAL colors
//     (identifying which side is which, or a fitness/urgency level) and stay
//     unchanged across visual refreshes. Faz 17 replaced the Faz 10 light
//     "pitch green on off-white" look with a dark, premium "career mode"
//     aesthetic (near-black backgrounds, warm gold as the dominant accent) —
//     project owner feedback that the light theme still read as generic
//     next to reference football-manager UIs. [primary] (deep pitch green)
//     is kept for the literal pitch background and any place that still
//     needs "grass", while [accent] (warm gold) is now the dominant
//     interactive/highlight color across buttons, badges and selected states.
// TR: Uygulama genelinde kullanılan renk sabitleri. [homeTeam]/[awayTeam]/
//     [conditionHigh]/[conditionMedium]/[conditionLow]/[warning] FONKSİYONEL
//     renklerdir (hangi tarafın hangisi olduğunu ya da bir kondisyon/aciliyet
//     seviyesini belirler) ve görsel yenilemeler arasında değişmez. Faz 17,
//     Faz 10'un açık "kırık-beyaz üzerinde saha yeşili" görünümünün yerine
//     koyu, premium bir "kariyer modu" estetiği getirdi (neredeyse siyah arka
//     planlar, baskın vurgu rengi olarak sıcak altın) — proje sahibinin geri
//     bildirimi: açık tema, referans futbol menajerlik arayüzlerinin yanında
//     hâlâ jenerik okunuyordu. [primary] (koyu saha yeşili), sahanın kendi
//     arka planı ve hâlâ "çim" gerektiren yerler için korunur; [accent]
//     (sıcak altın) artık butonlar, rozetler ve seçili durumlar genelinde
//     baskın etkileşim/vurgu rengidir.
import 'package:flutter/material.dart';

abstract final class AppColors {
  static const Color homeTeam = Color(0xFF1E5FE0);
  static const Color awayTeam = Color(0xFFE0341E);

  static const Color primary = Color(0xFF1B6E4F);
  static const Color accent = Color(0xFFE0A63A);
  static const Color accentBright = Color(0xFFF4C863);

  static const Color background = Color(0xFF0C1210);
  static const Color surface = Color(0xFF161F1A);
  static const Color surfaceElevated = Color(0xFF202B24);
  static const Color border = Color(0xFF2B3830);

  static const Color textPrimary = Color(0xFFF3F1E7);
  static const Color textSecondary = Color(0xFF9CAA9F);

  static const Color conditionHigh = Color(0xFF2ECC71);
  static const Color conditionMedium = Color(0xFFF1C40F);
  static const Color conditionLow = Color(0xFFE74C3C);

  static const Color warning = Color(0xFFE74C3C);
}
