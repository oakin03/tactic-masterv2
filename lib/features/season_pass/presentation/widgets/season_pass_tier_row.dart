// EN: One season pass tier's row (Faz 14): tier number, the free reward box
//     (always claimable once reached) and the premium reward box (claimable
//     once reached AND the premium track is unlocked, otherwise shown
//     locked). Reused as-is for every one of maxSeasonPassTier rows.
// TR: Bir pass kademesinin satırı (Faz 14): kademe numarası, ücretsiz ödül
//     kutusu (ulaşılınca her zaman talep edilebilir) ve premium ödül
//     kutusu (ulaşılınca VE premium hat açıksa talep edilebilir, aksi
//     halde kilitli gösterilir). maxSeasonPassTier satırının her biri için
//     olduğu gibi yeniden kullanılır.
import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

class SeasonPassTierRow extends StatelessWidget {
  const SeasonPassTierRow({
    super.key,
    required this.tier,
    required this.isReached,
    required this.freeReward,
    required this.isFreeClaimed,
    required this.onClaimFree,
    required this.premiumReward,
    required this.isPremiumUnlocked,
    required this.isPremiumClaimed,
    required this.onClaimPremium,
  });

  final int tier;
  final bool isReached;
  final int freeReward;
  final bool isFreeClaimed;
  final VoidCallback? onClaimFree;
  final int premiumReward;
  final bool isPremiumUnlocked;
  final bool isPremiumClaimed;
  final VoidCallback? onClaimPremium;

  /// EN: Whether some reward on this tier is claimable right now — used to
  /// give the row itself an accent-gold border so the player's next action
  /// pops out from the already-claimed and still-locked tiers around it.
  /// TR: Bu kademedeki herhangi bir ödülün şu an talep edilebilir olup
  /// olmadığı — satırın kendisine altın vurgulu bir kenarlık vererek
  /// oyuncunun bir sonraki eylemini etrafındaki alınmış/hâlâ kilitli
  /// kademelerden öne çıkarmak için kullanılır.
  bool get _hasClaimableReward =>
      (isReached && !isFreeClaimed) || (isReached && isPremiumUnlocked && !isPremiumClaimed);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _hasClaimableReward ? AppColors.accent : AppColors.border),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              '$tier', // localization-ok: tier number
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isReached ? AppColors.textPrimary : AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: _RewardBox(
              icon: Icons.attach_money,
              amount: freeReward,
              isUnlocked: true,
              isReached: isReached,
              isClaimed: isFreeClaimed,
              onClaim: onClaimFree,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _RewardBox(
              icon: Icons.workspace_premium,
              amount: premiumReward,
              isUnlocked: isPremiumUnlocked,
              isReached: isReached,
              isClaimed: isPremiumClaimed,
              onClaim: onClaimPremium,
            ),
          ),
        ],
      ),
    );
  }
}

class _RewardBox extends StatelessWidget {
  const _RewardBox({
    required this.icon,
    required this.amount,
    required this.isUnlocked,
    required this.isReached,
    required this.isClaimed,
    required this.onClaim,
  });

  final IconData icon;
  final int amount;
  final bool isUnlocked;
  final bool isReached;
  final bool isClaimed;
  final VoidCallback? onClaim;

  @override
  Widget build(BuildContext context) {
    final canClaim = isUnlocked && isReached && !isClaimed;

    final Color borderColor;
    final Color backgroundColor;
    final Color contentColor;
    if (isClaimed) {
      borderColor = AppColors.border;
      backgroundColor = AppColors.surfaceElevated;
      contentColor = AppColors.conditionHigh;
    } else if (canClaim) {
      borderColor = AppColors.accent;
      backgroundColor = AppColors.accent.withValues(alpha: 0.16);
      contentColor = AppColors.accent;
    } else {
      borderColor = AppColors.border;
      backgroundColor = AppColors.surface;
      contentColor = AppColors.textSecondary;
    }

    return GestureDetector(
      onTap: canClaim ? onClaim : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isClaimed ? Icons.check_circle : (isUnlocked ? icon : Icons.lock),
              size: 16,
              color: contentColor,
            ),
            const SizedBox(width: 6),
            Text(
              '$amount', // localization-ok: numeric reward amount
              style: TextStyle(color: contentColor, fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
