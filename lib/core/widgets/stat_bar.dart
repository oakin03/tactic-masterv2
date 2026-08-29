// EN: A single compact stat comparison row for the live match's İstatistik
//     tab and the fixture detail's İstatistik tab (project doc sections 4
//     and 5.3 — the same widget serves both, per the project plan). Shows
//     the home value top-left, the away value top-right, and a thin bar
//     split proportionally between the two (project doc section 4.1's
//     example: 20 home shots vs 10 away shots draws a 20:10 bar). Home is
//     always blue, away always red (project doc section 4).
// TR: Canlı maçın İstatistik sekmesi ve fikstür detayının İstatistik
//     sekmesi için kompakt bir tekil istatistik karşılaştırma satırı (proje
//     dokümanı bölüm 4 ve 5.3 — proje planına göre aynı widget ikisine de
//     hizmet eder). Sol üstte ev sahibi değerini, sağ üstte deplasman
//     değerini gösterir, ikisi arasında orantılı bölünmüş ince bir bar
//     (proje dokümanı bölüm 4.1'in örneği: 20 ev şutu vs 10 deplasman şutu
//     20:10 oranında bir bar çizer). Ev sahibi her zaman mavi, deplasman her
//     zaman kırmızı (proje dokümanı bölüm 4).
import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

class StatBar extends StatelessWidget {
  const StatBar({
    super.key,
    required this.label,
    required this.homeValue,
    required this.awayValue,
    this.valueFormatter,
  });

  final String label;
  final num homeValue;
  final num awayValue;

  /// EN: Optional custom formatter for the displayed value (e.g. "1.8" for
  /// xG instead of the default integer-ish toString).
  /// TR: Gösterilen değer için isteğe bağlı özel biçimlendirici (örn. xG
  /// için varsayılan tam sayı benzeri toString yerine "1.8").
  final String Function(num value)? valueFormatter;

  int _flexFor(num value) => (value * 100).round().clamp(1, 1000000);

  String _format(num value) => valueFormatter?.call(value) ?? value.toString();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_format(homeValue), style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              Text(_format(awayValue), style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 2),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: SizedBox(
              height: 6,
              child: Row(
                children: [
                  Expanded(
                    flex: _flexFor(homeValue),
                    child: Container(color: AppColors.homeTeam),
                  ),
                  Expanded(
                    flex: _flexFor(awayValue),
                    child: Container(color: AppColors.awayTeam),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
