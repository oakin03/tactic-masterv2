// EN: The "İstatistik" tab of the live match screen (project doc section
//     4): a single-screen, non-scrolling, compact stack of StatBar rows for
//     the 9 tracked metrics (possession, shots, shots on target, xG, fouls,
//     yellow/red cards, offside, corners — no saves, per the doc).
// TR: Canlı maç ekranının "İstatistik" sekmesi (proje dokümanı bölüm 4):
//     takip edilen 9 metrik (top hakimiyeti, şut, isabetli şut, xG, faul,
//     sarı/kırmızı kart, ofsayt, korner — dokümana göre kurtarış yok) için
//     tek ekrana sığan, kaydırmasız, kompakt bir StatBar yığını.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';
import 'package:tactic_master/core/widgets/stat_bar.dart';
import 'package:tactic_master/features/match/domain/models/match_stats.dart';

class StatsTabView extends StatelessWidget {
  const StatsTabView({super.key, required this.stats});

  final MatchStats stats;

  @override
  Widget build(BuildContext context) {
    final home = stats.home;
    final away = stats.away;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            StatBar(
              label: 'stats.possession'.tr(),
              homeValue: home.possession,
              awayValue: away.possession,
              valueFormatter: (v) => '$v%',
            ),
            StatBar(label: 'stats.shots'.tr(), homeValue: home.shots, awayValue: away.shots),
            StatBar(
              label: 'stats.shots_on_target'.tr(),
              homeValue: home.shotsOnTarget,
              awayValue: away.shotsOnTarget,
            ),
            StatBar(
              label: 'stats.xg'.tr(),
              homeValue: home.xg,
              awayValue: away.xg,
              valueFormatter: (v) => v.toStringAsFixed(2),
            ),
            StatBar(label: 'stats.fouls'.tr(), homeValue: home.fouls, awayValue: away.fouls),
            StatBar(
              label: 'stats.yellow_cards'.tr(),
              homeValue: home.yellowCards,
              awayValue: away.yellowCards,
            ),
            StatBar(
              label: 'stats.red_cards'.tr(),
              homeValue: home.redCards,
              awayValue: away.redCards,
            ),
            StatBar(label: 'stats.offside'.tr(), homeValue: home.offside, awayValue: away.offside),
            StatBar(label: 'stats.corner'.tr(), homeValue: home.corners, awayValue: away.corners),
          ],
        ),
      ),
    );
  }
}
