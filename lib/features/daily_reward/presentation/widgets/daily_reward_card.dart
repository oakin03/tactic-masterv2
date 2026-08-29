// EN: The home screen's daily-login reward card (Faz 18 — see
//     daily_reward_catalog.dart's header for the full spec). Shows the
//     [dailyRewardCycleLength]-day cycle as a row of pips (claimed/current/
//     upcoming), what today's reward actually is, and a claim button —
//     labeled "reklam izle" per the project owner's ad-gating spec, though
//     it claims instantly for now (lib/core/time_rush.dart's kAdsEnabled).
// TR: Ana ekranın günlük giriş ödülü kartı (Faz 18 — tam spesifikasyon için
//     daily_reward_catalog.dart'ın başlığına bakın). [dailyRewardCycleLength]
//     günlük döngüyü bir dizi nokta olarak (talep edilmiş/mevcut/gelecek),
//     bugünkü ödülün gerçekte ne olduğunu, ve bir talep butonunu gösterir —
//     proje sahibinin reklam-kapılama talimatına göre "reklam izle" olarak
//     etiketlenmiş, ama şimdilik anında talep ediyor (lib/core/
//     time_rush.dart'ın kAdsEnabled'ı).
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

import '../../domain/daily_reward_catalog.dart';
import '../../domain/models/daily_reward_state.dart';

class DailyRewardCard extends StatelessWidget {
  const DailyRewardCard({
    super.key,
    required this.state,
    required this.isBusy,
    required this.onClaim,
  });

  final DailyRewardState state;
  final bool isBusy;
  final VoidCallback onClaim;

  String _entryLabel(DailyRewardEntry entry) {
    if (entry.isPack) return 'daily_reward.pack_reward'.tr();
    if (entry.diamonds > 0) return '+${entry.diamonds}💎'; // localization-ok: currency amount
    return '+${entry.softCurrency}'; // localization-ok: currency amount
  }

  @override
  Widget build(BuildContext context) {
    final canClaim = state.canClaimToday;
    final dayIndex = state.nextDayIndex;
    final todayEntry = dailyRewardCatalog[dayIndex - 1];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.card_giftcard, color: AppColors.accent),
              const SizedBox(width: 8),
              Text(
                'daily_reward.title'.tr(),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var day = 1; day <= dailyRewardCycleLength; day++) _dayPip(day, dayIndex, canClaim),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: (!canClaim || isBusy) ? null : onClaim,
              icon: isBusy
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.play_circle_outline, size: 18),
              label: Text(
                canClaim
                    ? 'daily_reward.claim_button'.tr(namedArgs: {'reward': _entryLabel(todayEntry)})
                    : 'daily_reward.already_claimed'.tr(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayPip(int day, int currentDayIndex, bool canClaim) {
    final isPast = day < currentDayIndex || (day == currentDayIndex && !canClaim);
    final isCurrent = day == currentDayIndex && canClaim;
    final color = isPast
        ? AppColors.conditionHigh
        : isCurrent
            ? AppColors.accent
            : AppColors.surfaceElevated;

    return Column(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: isCurrent ? AppColors.accentBright : AppColors.border, width: isCurrent ? 2 : 1),
          ),
          alignment: Alignment.center,
          child: isPast
              ? const Icon(Icons.check, size: 16, color: Colors.black)
              : Text(
                  '$day', // localization-ok: a plain day number, not user-facing text
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isCurrent ? Colors.black : AppColors.textSecondary,
                  ),
                ),
        ),
      ],
    );
  }
}
