// EN: One facility's card (Faz 13; Faz 18 added the time-based
//     upgrade-in-progress state): icon, display name/description, level
//     badge, and an upgrade button showing its cost — disabled when the
//     facility is already at [maxFacilityLevel] or the wallet can't afford
//     it. While an upgrade is running, the cost button is replaced by a
//     live countdown plus two rush actions: "reklam izle" (free for
//     now — see lib/core/time_rush.dart's kAdsEnabled) and "elmasla bitir"
//     (cost scales with remaining time).
// TR: Bir tesisin kartı (Faz 13; Faz 18, zaman tabanlı yükseltme-devam-
//     ediyor durumunu ekledi): ikon, görünen ad/açıklama, seviye rozeti, ve
//     maliyetini gösteren bir yükseltme butonu — tesis zaten
//     [maxFacilityLevel]'deyse ya da cüzdan karşılayamıyorsa devre dışı. Bir
//     yükseltme sürerken, maliyet butonunun yerini canlı bir geri sayım artı
//     iki hızlandırma aksiyonu alır: "reklam izle" (şimdilik ücretsiz — bkz.
//     lib/core/time_rush.dart'ın kAdsEnabled'ı) ve "elmasla bitir" (maliyet
//     kalan süreyle ölçeklenir).
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';
import 'package:tactic_master/core/widgets/countdown_timer_text.dart';
import 'package:tactic_master/features/facility/domain/models/facility_type.dart';

class FacilityCard extends StatelessWidget {
  const FacilityCard({
    super.key,
    required this.type,
    required this.level,
    required this.cost,
    required this.canAfford,
    required this.isBusy,
    required this.onUpgrade,
    this.upgradeCompletesAt,
    this.diamondBalance = 0,
    this.onRushWithAd,
    this.onRushWithDiamonds,
    this.onDue,
  });

  final FacilityType type;
  final int level;

  /// EN: Null when the facility is already at [maxFacilityLevel].
  /// TR: Tesis zaten [maxFacilityLevel]'deyse null.
  final int? cost;
  final bool canAfford;
  final bool isBusy;
  final VoidCallback onUpgrade;

  /// EN: Non-null while an upgrade is in progress — switches the card into
  /// its countdown/rush layout.
  /// TR: Bir yükseltme sürerken null değildir — kartı geri sayım/
  /// hızlandırma yerleşimine geçirir.
  final DateTime? upgradeCompletesAt;
  final int diamondBalance;
  final VoidCallback? onRushWithAd;
  final VoidCallback? onRushWithDiamonds;
  final VoidCallback? onDue;

  IconData get _icon => switch (type) {
        FacilityType.trainingGround => Icons.fitness_center,
        FacilityType.medicalCenter => Icons.local_hospital,
        FacilityType.pitchQuality => Icons.grass,
        FacilityType.fanZone => Icons.celebration,
        FacilityType.youthAcademy => Icons.school,
        FacilityType.stadium => Icons.stadium,
      };

  @override
  Widget build(BuildContext context) {
    final isMaxed = cost == null;
    final upgrading = upgradeCompletesAt != null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: upgrading ? AppColors.accent : AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(_icon, color: AppColors.accent),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'facility.types.${type.code}.name'.tr(),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                    Text(
                      'facility.types.${type.code}.description'.tr(),
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isMaxed
                            ? 'facility.max_level_badge'.tr()
                            : 'facility.level_label'.tr(namedArgs: {'level': '$level', 'max': '$maxFacilityLevel'}),
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.accent),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (!isMaxed && !upgrading)
                FilledButton.icon(
                  onPressed: (isBusy || !canAfford) ? null : onUpgrade,
                  icon: isBusy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          type.currency == FacilityCurrency.diamonds ? Icons.diamond : Icons.attach_money,
                          size: 16,
                        ),
                  label: Text('facility.upgrade_button'.tr(namedArgs: {'cost': '$cost'})),
                ),
            ],
          ),
          if (upgrading) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.timer, size: 16, color: AppColors.accent),
                const SizedBox(width: 6),
                CountdownTimerText(
                  completesAt: upgradeCompletesAt!,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.accent),
                  onDue: onDue,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onRushWithAd,
                    icon: const Icon(Icons.play_circle_outline, size: 16),
                    label: Text('facility.rush_ad_button'.tr()),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onRushWithDiamonds,
                    icon: const Icon(Icons.diamond, size: 16),
                    label: Text('facility.rush_diamonds_button'.tr()),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
