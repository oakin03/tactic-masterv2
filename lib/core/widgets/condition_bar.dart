// EN: Thin horizontal condition (fatigue) bar for the live match's
//     Kondisyon tab (project doc section 3.1) — color transitions green ->
//     yellow -> red as the value drops. Shared between the home and away
//     columns; the caller controls which side the bar sits on relative to
//     the player's name (project doc: bar sits to the right of the name for
//     the home team, to the left for the away team — a mirrored layout).
// TR: Canlı maç Kondisyon sekmesi için ince yatay kondisyon (yorgunluk)
//     barı (proje dokümanı bölüm 3.1) — değer düştükçe yeşil -> sarı ->
//     kırmızı renk geçişi yapar. Ev sahibi ve deplasman sütunları arasında
//     paylaşılır; barın oyuncu isminin hangi tarafında duracağını çağıran
//     taraf kontrol eder (proje dokümanı: bar ev sahibi takımda ismin
//     sağında, deplasman takımında solunda — ayna düzen).
import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

// EN: Faz 17 — the progress track background was `Colors.black12`, tuned for
//     the old light theme; against the new near-black background it read as
//     almost invisible, so it now uses [AppColors.surfaceElevated] like the
//     other progress bars added in this pass (see tactics_screen.dart's
//     Kondisyon bar).
// TR: Faz 17 — ilerleme çubuğu arka planı eski açık tema için ayarlanmış
//     `Colors.black12` idi; yeni neredeyse siyah arka plana karşı neredeyse
//     görünmez okunuyordu, bu yüzden artık bu geçişte eklenen diğer ilerleme
//     çubukları gibi (bkz. tactics_screen.dart'ın Kondisyon barı)
//     [AppColors.surfaceElevated] kullanıyor.

class ConditionBar extends StatelessWidget {
  const ConditionBar({super.key, required this.value, this.width = 64});

  /// EN: Condition percentage, 0-100.
  /// TR: Kondisyon yüzdesi, 0-100.
  final int value;
  final double width;

  Color get _color {
    if (value >= 66) return AppColors.conditionHigh;
    if (value >= 33) return AppColors.conditionMedium;
    return AppColors.conditionLow;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: value / 100,
              minHeight: 6,
              backgroundColor: AppColors.surfaceElevated,
              valueColor: AlwaysStoppedAnimation<Color>(_color),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$value%', // localization-ok: numeric percentage
            style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
