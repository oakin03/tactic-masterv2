// EN: Faz 12 — a pure, deterministic function driving the live match
//     screen's "goal probability" momentum bar (replaces the old bouncing-
//     ball pitch animation). This is NOT a real win-probability model: like
//     every other number in MatchEngine, it's the developer's placeholder per the
//     project plan (section 17) — a smoothed random walk, seeded by the
//     fixture so it's reproducible, gently biased toward the stronger side
//     via [strengthDiff]. Returns the home side's share of momentum in
//     [0, 100]; the away share is always `100 - result`.
// TR: Faz 12 — canlı maç ekranının "gol olasılığı" momentum barını süren saf,
//     deterministik bir fonksiyon (eski zıplayan-top saha animasyonunun
//     yerini alır). Bu GERÇEK bir kazanma-olasılığı modeli DEĞİL:
//     MatchEngine'deki her sayı gibi, proje planına (bölüm 17) göre geliştiricinin
//     yer tutucusu — fikstürle tohumlanmış (tekrarlanabilir olması için),
//     [strengthDiff] ile daha güçlü tarafa hafifçe yanlı, yumuşatılmış bir
//     rastgele yürüyüş. Ev sahibi tarafın momentum payını [0, 100] aralığında
//     döner; deplasman payı her zaman `100 - sonuç`tur.
import 'dart:math';

/// EN: [minute] 0-90, [strengthDiff] home-minus-away average rating (same
/// scale MatchEngine.simulate uses), [seed] ties the walk to one specific
/// match so replaying/rebuilding the widget doesn't jitter the bar.
/// TR: [minute] 0-90, [strengthDiff] ev sahibi eksi deplasman ortalama
/// rating (MatchEngine.simulate'in kullandığı aynı ölçek), [seed] yürüyüşü
/// belirli bir maça bağlar, böylece widget'ı yeniden oynatmak/yeniden inşa
/// etmek barı titretmez.
double momentumAt({
  required int minute,
  required double strengthDiff,
  required int seed,
}) {
  final clampedMinute = minute.clamp(0, 90);
  final bias = (50 + strengthDiff * 1.2).clamp(20.0, 80.0);

  // EN: Deterministic smoothed walk: sum a handful of fixed-frequency sine
  //     waves (phase derived from the seed) around the strength-based bias,
  //     so the bar drifts continuously instead of jumping randomly minute to
  //     minute, without needing to carry state between ticks.
  // TR: Deterministik yumuşatılmış yürüyüş: sertlik-tabanlı bias etrafında
  //     birkaç sabit frekanslı sinüs dalgasının (fazı seed'den türetilmiş)
  //     toplamı, böylece bar tik'ler arasında rastgele sıçramak yerine
  //     sürekli sürüklenir, tik'ler arasında state taşımaya gerek kalmaz.
  final random = Random(seed);
  final phase1 = random.nextDouble() * 2 * pi;
  final phase2 = random.nextDouble() * 2 * pi;
  final phase3 = random.nextDouble() * 2 * pi;

  final wave = 14 * sin(clampedMinute / 9 + phase1) +
      8 * sin(clampedMinute / 4.3 + phase2) +
      4 * sin(clampedMinute / 1.7 + phase3);

  return (bias + wave).clamp(2.0, 98.0);
}
