// EN: The bottom sheet opened by tapping a player's card (Faz 12 — live
//     match pitch; Faz 18 — promoted to lib/core/widgets so the tactics
//     screen's pitch/bench/reserve cards can open the exact same sheet, per
//     project owner feedback that the game had no player profile screen at
//     all: "oyuncuların profil ekranı yok, oyuncuların özellikleri
//     gözükmüyor"). Shows photo/name/position/rating, an xp progress bar
//     toward the next growth check (see player_growth.dart), a position-
//     appropriate attribute grid (goalkeepers see reflexes/saving/etc.,
//     outfield players see pace/shotPower/etc. — see PlayerAttributes'
//     header for why every player technically has every field), and
//     cumulative career stats. Read-only — no editing here.
// TR: Bir oyuncu kartına dokunarak açılan alt sayfa (Faz 12 — canlı maç
//     sahası; Faz 18 — taktik ekranının saha/yedek/rezerv kartlarının da
//     birebir aynı sayfayı açabilmesi için lib/core/widgets'a taşındı, proje
//     sahibinin oyunda hiç oyuncu profil ekranı olmadığına dair geri
//     bildirimine göre: "oyuncuların profil ekranı yok, oyuncuların
//     özellikleri gözükmüyor"). Fotoğraf/isim/mevki/rating, bir sonraki
//     gelişim kontrolüne doğru bir xp ilerleme barı (bkz.
//     player_growth.dart), mevkiye uygun bir özellik ızgarası (kaleciler
//     refleks/kurtarış vb. görür, saha oyuncuları hız/şut gücü vb. görür —
//     her oyuncunun teknik olarak neden her alana sahip olduğu için
//     PlayerAttributes'ın başlığına bakın), ve kümülatif kariyer
//     istatistikleri gösterir. Salt okunur — burada düzenleme yok.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';
import 'package:tactic_master/features/player/domain/models/player.dart';
import 'package:tactic_master/features/player/domain/models/player_position.dart';
import 'package:tactic_master/features/player/domain/player_growth.dart';

import 'player_photo.dart';

Future<void> showPlayerProfileSheet(BuildContext context, Player player) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (context) => _PlayerProfileSheet(player: player),
  );
}

class _PlayerProfileSheet extends StatelessWidget {
  const _PlayerProfileSheet({required this.player});

  final Player player;

  @override
  Widget build(BuildContext context) {
    final attributes = player.position == PlayerPosition.goalkeeper
        ? {
            'player_profile.attr_reflexes': player.attributes.reflexes,
            'player_profile.attr_positioning': player.attributes.positioning,
            'player_profile.attr_saving': player.attributes.saving,
            'player_profile.attr_jumping': player.attributes.jumping,
            'player_profile.attr_one_on_ones': player.attributes.oneOnOnes,
            'player_profile.attr_passing': player.attributes.passing,
            'player_profile.attr_long_passing': player.attributes.longPassing,
            'player_profile.attr_stamina': player.attributes.stamina,
            'player_profile.attr_injury_risk': player.attributes.injuryRisk,
          }
        : {
            'player_profile.attr_pace': player.attributes.pace,
            'player_profile.attr_shot_power': player.attributes.shotPower,
            'player_profile.attr_passing': player.attributes.passing,
            'player_profile.attr_strength': player.attributes.strength,
            'player_profile.attr_heading': player.attributes.heading,
            'player_profile.attr_defending': player.attributes.defending,
            'player_profile.attr_dribbling': player.attributes.dribbling,
            'player_profile.attr_stamina': player.attributes.stamina,
            'player_profile.attr_work_rate': player.attributes.workRate,
            'player_profile.attr_aggression': player.attributes.aggression,
            'player_profile.attr_injury_risk': player.attributes.injuryRisk,
          };

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  SizedBox(
                    width: 64,
                    height: 64,
                    child: PlayerAvatarImage(playerId: player.id),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          player.name, // localization-ok: player name
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                        Text(
                          '${player.position.code} · ${player.overallRating} · ${player.attributes.heightCm}cm', // localization-ok: position code + numeric rating/height
                          style: const TextStyle(fontSize: 13, color: AppColors.accent, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _xpBar(context),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    _StatChip(label: 'player_profile.age'.tr(), value: '${player.age}'),
                    _StatChip(label: 'player_profile.stamina'.tr(), value: '${player.stamina}'),
                    _StatChip(label: 'player_profile.potential'.tr(), value: '${player.potential}'),
                    _StatChip(label: 'player_profile.level'.tr(), value: '${player.level}'),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _sectionLabel('player_profile.attributes_title'.tr()),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 10,
                  children: [
                    for (final entry in attributes.entries)
                      SizedBox(
                        width: (MediaQuery.of(context).size.width - 72) / 2,
                        child: _AttributeBar(label: entry.key.tr(), value: entry.value),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _sectionLabel('player_profile.career_title'.tr()),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    _StatChip(label: 'player_profile.appearances'.tr(), value: '${player.careerAppearances}'),
                    _StatChip(label: 'player_profile.goals'.tr(), value: '${player.careerGoals}'),
                    _StatChip(label: 'player_profile.yellow_cards'.tr(), value: '${player.careerYellowCards}'),
                    _StatChip(label: 'player_profile.red_cards'.tr(), value: '${player.careerRedCards}'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _xpBar(BuildContext context) {
    final maxedOut = player.overallRating >= player.potential;
    final progress = (player.xp % xpPerGrowthCheck) / xpPerGrowthCheck;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'player_profile.xp_title'.tr(),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondary, letterSpacing: 0.5),
            ),
            Text(
              'player_profile.xp_progress'.tr(namedArgs: {
                'current': '${player.xp % xpPerGrowthCheck}',
                'total': '$xpPerGrowthCheck',
              }),
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: maxedOut ? 1 : progress,
            minHeight: 8,
            backgroundColor: AppColors.surfaceElevated,
            valueColor: AlwaysStoppedAnimation(maxedOut ? AppColors.conditionHigh : AppColors.accent),
          ),
        ),
      ],
    );
  }

  Widget _sectionLabel(String text) => Text(
        text,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.accent, letterSpacing: 0.5),
      );
}

class _AttributeBar extends StatelessWidget {
  const _AttributeBar({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            Text(
              '$value', // localization-ok: a plain number, not user-facing text
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
          ],
        ),
        const SizedBox(height: 3),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: (value / 99).clamp(0, 1),
            minHeight: 5,
            backgroundColor: AppColors.surfaceElevated,
            valueColor: const AlwaysStoppedAnimation(AppColors.accent),
          ),
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
