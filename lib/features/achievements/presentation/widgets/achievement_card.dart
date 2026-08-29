// EN: One achievement's card (Başarılar ekranı): its description (with the
//     tier's target already substituted in), a progress bar (current
//     counter value / target, clamped to 1.0), the diamond reward, and a
//     claim button enabled only once reached and not yet claimed — shows a
//     checkmark + "Alındı" once it has been. Reused as-is for every tier of
//     every category, same "one dumb reusable row widget" convention as
//     SeasonPassTierRow.
// TR: Bir başarının kartı (Başarılar ekranı): açıklaması (kademenin hedefi
//     zaten yerleştirilmiş), bir ilerleme çubuğu (mevcut sayaç değeri /
//     hedef, 1.0'a sınırlı), elmas ödülü, ve sadece ulaşılınca ve henüz
//     talep edilmemişken etkin olan bir talep butonu — talep edildikten
//     sonra bir onay işareti + "Alındı" gösterir. Her kategorinin her
//     kademesi için olduğu gibi yeniden kullanılır, SeasonPassTierRow ile
//     aynı "bir aptal yeniden kullanılabilir satır widget'ı" geleneği.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

class AchievementCard extends StatelessWidget {
  const AchievementCard({
    super.key,
    required this.description,
    required this.currentValue,
    required this.target,
    required this.diamondReward,
    required this.isClaimed,
    required this.onClaim,
  });

  final String description;
  final int currentValue;
  final int target;
  final int diamondReward;
  final bool isClaimed;

  /// EN: Null when not yet reached or already claimed — the screen decides
  /// eligibility, this widget only renders whatever it's handed.
  /// TR: Henüz ulaşılmamışsa ya da zaten talep edilmişse null — uygunluğa
  /// ekran karar verir, bu widget sadece kendisine verileni render eder.
  final VoidCallback? onClaim;

  bool get _isReached => currentValue >= target;

  @override
  Widget build(BuildContext context) {
    final progress = target == 0 ? 1.0 : (currentValue / target).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: (_isReached && !isClaimed) ? AppColors.accent : AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  description,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.diamond, color: AppColors.accent, size: 16),
              const SizedBox(width: 4),
              Text(
                '$diamondReward', // localization-ok: numeric reward amount
                style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.accent, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: AppColors.surfaceElevated,
              valueColor: AlwaysStoppedAnimation(isClaimed ? AppColors.conditionHigh : AppColors.accent),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'achievements.progress'.tr(
                  namedArgs: {'current': '${currentValue.clamp(0, target)}', 'target': '$target'},
                ),
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              if (isClaimed)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_circle, color: AppColors.conditionHigh, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      'achievements.claimed'.tr(),
                      style: const TextStyle(color: AppColors.conditionHigh, fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ],
                )
              else
                SizedBox(
                  height: 30,
                  child: FilledButton(
                    onPressed: onClaim,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: AppColors.background,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    child: Text('achievements.claim'.tr(), style: const TextStyle(fontSize: 12)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
