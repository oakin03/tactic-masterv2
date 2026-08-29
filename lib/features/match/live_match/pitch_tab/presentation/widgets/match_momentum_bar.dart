// EN: Faz 12 — thick, dynamic "goal probability" bar replacing the old
//     bouncing-ball pitch animation: a single horizontal split, home color on
//     the left / away color on the right, whose split point moves every
//     simulated minute per momentum.dart's momentumAt(). Purely cosmetic
//     (see that file's header for why), same functional home/away colors
//     used everywhere else (AppColors.homeTeam/awayTeam).
// TR: Faz 12 — eski zıplayan-top saha animasyonunun yerini alan kalın,
//     dinamik bir "gol olasılığı" barı: tek bir yatay bölünme, solda ev
//     sahibi rengi / sağda deplasman rengi, bölünme noktası her simüle
//     edilen dakika momentum.dart'ın momentumAt()'ına göre hareket eder.
//     Tamamen kozmetik (nedeni için o dosyanın başlık yorumuna bakın), her
//     yerde kullanılan aynı fonksiyonel ev sahibi/deplasman renkleri
//     (AppColors.homeTeam/awayTeam).
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';
import 'package:tactic_master/features/match/domain/momentum.dart';

class MatchMomentumBar extends StatelessWidget {
  const MatchMomentumBar({
    super.key,
    required this.minute,
    required this.strengthDiff,
    required this.seed,
  });

  final int minute;
  final double strengthDiff;
  final int seed;

  @override
  Widget build(BuildContext context) {
    final homeShare = momentumAt(minute: minute, strengthDiff: strengthDiff, seed: seed);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'match.momentum_label'.tr(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: 28,
              child: Row(
                children: [
                  Expanded(
                    flex: homeShare.round().clamp(1, 99),
                    child: Container(color: AppColors.homeTeam),
                  ),
                  Expanded(
                    flex: (100 - homeShare).round().clamp(1, 99),
                    child: Container(color: AppColors.awayTeam),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
