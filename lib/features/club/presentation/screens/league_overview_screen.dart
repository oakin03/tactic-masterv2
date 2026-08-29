// EN: "Lig Genel Bakış" (League Overview) screen — project owner request:
//     the user should be able to see every league tier in the game and know
//     exactly how far they can progress, plus what finishing 1st/2nd in a
//     season pays. Shows all 20 tiers (4 LeagueType values x levels 5..1
//     each) as a ladder, ordered from the game's ceiling (Platinum 1) at the
//     top down to the floor (Bronze 5) at the bottom — the same "best rank
//     at the top" convention StandingsTable already uses. Grouped by league
//     TYPE (not level) since leaguePlacementReward (see league_rewards.dart)
//     scales per type, not per level within it, so each type gets a single
//     reward summary sub-row covering all 5 of its levels. The club's own
//     current tier is highlighted with a "you are here" badge, reusing the
//     accent-tint-on-own-row idea from StandingsTable. Purely a read-only
//     display screen — no writes, no new domain logic.
// TR: "Lig Genel Bakış" ekranı — proje sahibinin talebi: kullanıcı
//     oyundaki her lig kademesini görebilmeli ve tam olarak ne kadar
//     ilerleyebileceğini, ayrıca bir sezonu 1. ya da 2. bitirmenin neyi
//     ödediğini bilmeli. Oyundaki 20 kademeyi (4 LeagueType değeri x her biri
//     5..1 seviye) bir merdiven olarak gösterir, oyunun tavanından (Platinum
//     1) en üstte başlayıp tabanına (Bronze 5) en altta biterek sıralanır —
//     StandingsTable'ın zaten kullandığı "en iyi sıra en üstte" kuralının
//     aynısı. Lig SEVİYESİNE değil TÜRÜNE göre gruplanır çünkü
//     leaguePlacementReward (bkz. league_rewards.dart) seviyeye değil türe
//     göre ölçeklenir, bu yüzden her tür kendi 5 seviyesini kapsayan tek bir
//     ödül özet alt satırı alır. Kulübün kendi mevcut kademesi bir
//     "buradasın" rozetiyle vurgulanır; StandingsTable'ın kendi satırını
//     vurgu rengiyle boyama fikri yeniden kullanılır. Salt görüntüleme
//     ekranıdır — yazma yok, yeni domain mantığı yok.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

import '../../domain/league_rewards.dart';
import '../../domain/models/league_type.dart';
import '../providers/club_providers.dart';

class LeagueOverviewScreen extends ConsumerWidget {
  const LeagueOverviewScreen({super.key});

  /// EN: Top (best/ceiling) to bottom (worst/floor) — the mirror image of
  /// the worst-to-best sequence [nextLeague] walks in league_progression.dart.
  /// TR: Üst (en iyi/tavan) yerine alt (en kötü/taban) — league_progression.
  /// dart'taki [nextLeague]'in yürüdüğü en kötüden en iyiye sıranın aynası.
  static const _typeOrder = [
    LeagueType.platinum,
    LeagueType.gold,
    LeagueType.silver,
    LeagueType.bronze,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final club = ref.watch(currentClubProvider).value;

    return Scaffold(
      appBar: AppBar(title: Text('league_overview.title'.tr())),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'league_overview.subtitle'.tr(),
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          for (final type in _typeOrder) ...[
            _LeagueTypeCard(
              type: type,
              currentType: club?.leagueType,
              currentLevel: club?.leagueLevel,
            ),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}

class _LeagueTypeCard extends StatelessWidget {
  const _LeagueTypeCard({
    required this.type,
    required this.currentType,
    required this.currentLevel,
  });

  final LeagueType type;
  final LeagueType? currentType;
  final int? currentLevel;

  @override
  Widget build(BuildContext context) {
    // EN: rank 0/1 always yield a reward — leaguePlacementReward only
    //     returns null outside the top 2, and we never ask for that.
    // TR: rank 0/1 her zaman bir ödül döner — leaguePlacementReward sadece
    //     ilk 2'nin dışında null döner, biz bunu hiç istemiyoruz.
    final firstReward = leaguePlacementReward(leagueType: type, rank: 0)!;
    final secondReward = leaguePlacementReward(leagueType: type, rank: 1)!;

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
          Text(
            'leagues.${type.code}'.tr(),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.accent),
          ),
          const SizedBox(height: 12),
          _RewardRow(label: 'league_overview.first_place'.tr(), reward: firstReward),
          const SizedBox(height: 8),
          _RewardRow(label: 'league_overview.second_place'.tr(), reward: secondReward),
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 10),
          for (var level = 1; level <= 5; level++)
            _TierRow(
              type: type,
              level: level,
              isCurrent: currentType == type && currentLevel == level,
            ),
        ],
      ),
    );
  }
}

class _RewardRow extends StatelessWidget {
  const _RewardRow({required this.label, required this.reward});

  final String label;
  final LeaguePlacementReward reward;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 56,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _RewardChip(
                icon: Icons.diamond,
                text: 'shop.wallet_diamonds'.tr(namedArgs: {'amount': '${reward.diamonds}'}),
              ),
              _RewardChip(
                icon: Icons.monetization_on,
                text: 'shop.wallet_soft_currency'.tr(namedArgs: {'amount': '${reward.softCurrency}'}),
              ),
              _RewardChip(
                icon: Icons.card_giftcard,
                text: 'league_overview.pack_reward'.tr(namedArgs: {'count': '${reward.packPlayerCount}'}),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RewardChip extends StatelessWidget {
  const _RewardChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.accent),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 12, color: AppColors.textPrimary)),
      ],
    );
  }
}

class _TierRow extends StatelessWidget {
  const _TierRow({required this.type, required this.level, required this.isCurrent});

  final LeagueType type;
  final int level;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isCurrent ? AppColors.accent.withValues(alpha: 0.16) : AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isCurrent ? AppColors.accent : AppColors.border, width: isCurrent ? 1.4 : 1),
      ),
      child: Row(
        children: [
          Text(
            '${'leagues.${type.code}'.tr()} $level',
            style: TextStyle(
              fontSize: 14,
              fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
              color: isCurrent ? AppColors.accent : AppColors.textPrimary,
            ),
          ),
          if (isCurrent) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'league_overview.you_are_here'.tr(),
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.background),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
