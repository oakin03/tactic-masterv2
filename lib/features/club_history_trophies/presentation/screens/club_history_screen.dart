// EN: Club history / trophy cabinet screen (project doc section 8): a grid
//     of earned trophies, one per league type plus the online tournament,
//     each showing separate offline/online win counts (section 8.2).
//     Trophies with zero of both counts are filtered out entirely.
// TR: Kulüp geçmişi / kupa dolabı ekranı (proje dokümanı bölüm 8): lig türü
//     başına bir tane artı online turnuva olmak üzere kazanılan kupaların
//     bir grid'i, her biri ayrı offline/online kazanma sayılarını gösterir
//     (bölüm 8.2). İkisi de sıfır olan kupalar tamamen filtrelenir.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

import '../../domain/models/trophy.dart';
import '../providers/trophies_providers.dart';

class ClubHistoryScreen extends ConsumerWidget {
  const ClubHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trophiesAsync = ref.watch(currentTrophiesProvider);

    return Scaffold(
      appBar: AppBar(title: Text('club_history.title'.tr())),
      body: trophiesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text('common.error_generic'.tr())),
        data: (trophies) {
          final earned = trophies.where((t) => t.isEarned).toList();

          if (earned.isEmpty) {
            return Center(child: Text('club_history.no_trophies_yet'.tr()));
          }

          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 0.9,
            ),
            itemCount: earned.length,
            itemBuilder: (context, index) => _TrophyTile(trophy: earned[index]),
          );
        },
      ),
    );
  }
}

class _TrophyTile extends StatelessWidget {
  const _TrophyTile({required this.trophy});

  final Trophy trophy;

  Color get _color => switch (trophy.id) {
        TrophyId.bronze => const Color(0xFFCD7F32),
        TrophyId.silver => const Color(0xFFC0C0C0),
        TrophyId.gold => const Color(0xFFFFD700),
        TrophyId.platinum => const Color(0xFFB4C7DC),
        TrophyId.onlineTournament => const Color(0xFF6C5CE7),
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: _color.withValues(alpha: 0.18), shape: BoxShape.circle),
            child: Icon(Icons.emoji_events, size: 28, color: _color),
          ),
          const SizedBox(height: 8),
          Text(
            trophy.id == TrophyId.onlineTournament
                ? 'club_history.online_tournament_trophy'.tr()
                : 'leagues.${trophy.id.code}'.tr(),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _CountBadge(label: 'club_overview.offline'.tr(), count: trophy.offlineCount),
              _CountBadge(label: 'club_overview.online'.tr(), count: trophy.onlineCount),
            ],
          ),
        ],
      ),
    );
  }
}

/// EN: A small label/count pair used inside [_TrophyTile] — mirrors the
/// [AppColors.textSecondary] label / [AppColors.accent] value pairing used
/// throughout the app's other dashboard-style cards so the trophy grid reads
/// consistently with home and club overview.
/// TR: [_TrophyTile] içinde kullanılan küçük bir etiket/sayı çifti —
/// uygulamanın diğer dashboard tarzı kartlarında kullanılan
/// [AppColors.textSecondary] etiket / [AppColors.accent] değer eşleşmesini
/// yansıtır, böylece kupa grid'i ana sayfa ve kulüp genel bakışla tutarlı
/// görünür.
class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '$count', // localization-ok: a plain count, not user-facing text
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.accent),
        ),
      ],
    );
  }
}
